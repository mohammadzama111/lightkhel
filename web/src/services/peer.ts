// PeerJS multiplayer: no server to deploy, no account. Host-authoritative rooms.
import Peer, {DataConnection} from 'peerjs';
import type {
  GameSpec,
  MatchMode,
  PlayerSnapshot,
  PodiumEntry,
  RoomSnapshot,
  ServerMessage,
  Team,
} from '../types/game';
import {BUNDLED_SPEC} from './spec';
import {computeEffectiveStats} from './spec';

type SockState = 'connecting' | 'open' | 'closed';
type Msg = Record<string, unknown> & {type: string};

const CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const PEER_PREFIX = 'lightkhel-v1-';
const RESPAWN_MS = 3000;

export function randomRoomCode(len = 4): string {
  let out = '';
  const arr = new Uint32Array(len);
  if (typeof crypto !== 'undefined' && crypto.getRandomValues) crypto.getRandomValues(arr);
  for (let i = 0; i < len; i++) {
    const v = arr[i] || Math.floor(Math.random() * 0xffffffff);
    out += CODE_ALPHABET[v % CODE_ALPHABET.length];
  }
  return out;
}

interface PeerPlayer extends PlayerSnapshot {
  attachments: string[];
  connId: string | null;
}

class HostHub {
  code = '';
  mode: MatchMode = 'ffa';
  evenFooting = true;
  status: 'lobby' | 'active' | 'ended' = 'lobby';
  durationSec = BUNDLED_SPEC.rules.matchDurationSec;
  endsAt = 0;
  players = new Map<string, PeerPlayer>();
  private timer: ReturnType<typeof setInterval> | null = null;

  constructor(
    private spec: GameSpec,
    private sendTo: (playerId: string, msg: ServerMessage) => void,
    private broadcast: (msg: ServerMessage) => void
  ) {}

  private maxPlayers() {
    return this.mode === 'teams' ? this.spec.rules.maxPlayersTeams : this.spec.rules.maxPlayersFfa;
  }

  snapshot(): RoomSnapshot {
    const remainingSec = this.status === 'active' ? Math.max(0, Math.ceil((this.endsAt - Date.now()) / 1000)) : this.durationSec;
    return {
      code: this.code,
      mode: this.mode,
      evenFooting: this.evenFooting,
      status: this.status,
      durationSec: this.durationSec,
      remainingSec,
      players: [...this.players.values()].map((p) => ({
        id: p.id,
        name: p.name,
        team: p.team,
        health: p.health,
        maxHealth: p.maxHealth,
        ammo: p.ammo,
        maxAmmo: p.maxAmmo,
        reloading: p.reloading,
        kills: p.kills,
        deaths: p.deaths,
        assists: p.assists,
        score: p.score,
        alive: p.alive,
        weaponId: p.weaponId,
        skinId: p.skinId,
        tagCardId: p.tagCardId,
        jerseyRgb: p.jerseyRgb,
        isHost: p.isHost,
      })),
    };
  }

  private teamFor(index: number): Team {
    if (this.mode !== 'teams') return 'none';
    return index % 2 === 0 ? 'cyan' : 'gold';
  }

  private makePlayer(playerId: string, msg: Msg, isHost: boolean, index: number): PeerPlayer {
    const weaponId = String(msg.weapon_id ?? 'rifle_vanguard');
    const attachments = Array.isArray(msg.attachments) ? (msg.attachments as string[]) : [];
    const stats = computeEffectiveStats(this.spec, weaponId, attachments, this.evenFooting);
    const maxHp = this.spec.rules.baseHealth;
    return {
      id: playerId,
      name: String(msg.player_name ?? 'Player'),
      team: this.teamFor(index),
      health: maxHp,
      maxHealth: maxHp,
      ammo: stats?.magSize ?? 30,
      maxAmmo: stats?.magSize ?? 30,
      reloading: false,
      kills: 0,
      deaths: 0,
      assists: 0,
      score: 0,
      alive: true,
      weaponId,
      skinId: String(msg.skin_id ?? 'skin_tactical'),
      tagCardId: String(msg.tag_card_id ?? 'card_shaka'),
      jerseyRgb: (msg.jersey_rgb as PeerPlayer['jerseyRgb']) ?? {r: 56, g: 189, b: 248},
      isHost,
      attachments,
      connId: null,
    };
  }

  create(playerId: string, msg: Msg, connId: string | null, code: string) {
    this.code = code;
    this.mode = (msg.mode as MatchMode) ?? 'ffa';
    this.evenFooting = Boolean(msg.even_footing ?? true);
    this.status = 'lobby';
    this.players.clear();
    const p = this.makePlayer(playerId, msg, true, 0);
    p.connId = connId;
    this.players.set(playerId, p);
    this.sendTo(playerId, {type: 'welcome', player_id: playerId, room: this.snapshot()});
  }

  join(playerId: string, msg: Msg, connId: string | null) {
    if (this.players.size >= this.maxPlayers()) {
      this.sendTo(playerId, {type: 'error', code: 'room_full', message: 'Room full'});
      return;
    }
    if (this.status !== 'lobby') {
      this.sendTo(playerId, {type: 'error', code: 'match_running', message: 'Match already running'});
      return;
    }
    const p = this.makePlayer(playerId, msg, false, this.players.size);
    p.connId = connId;
    this.players.set(playerId, p);
    this.sendTo(playerId, {type: 'welcome', player_id: playerId, room: this.snapshot()});
    this.broadcast({type: 'room_state', room: this.snapshot()});
  }

  leave(playerId: string) {
    this.players.delete(playerId);
    if (this.players.size === 0) {
      this.stopTimer();
      return;
    }
    // Host leaving hands the host badge to the next player.
    if (![...this.players.values()].some((p) => p.isHost)) {
      const next = [...this.players.values()][0];
      next.isHost = true;
    }
    this.broadcast({type: 'room_state', room: this.snapshot()});
  }

  private stopTimer() {
    if (this.timer) clearInterval(this.timer);
    this.timer = null;
  }

  start(playerId: string) {
    const me = this.players.get(playerId);
    if (!me?.isHost || this.status !== 'lobby') return;
    this.status = 'active';
    this.durationSec = this.spec.rules.matchDurationSec;
    this.endsAt = Date.now() + this.durationSec * 1000;
    for (const p of this.players.values()) {
      p.health = p.maxHealth;
      p.alive = true;
      p.kills = 0;
      p.deaths = 0;
      p.score = 0;
    }
    this.broadcast({type: 'match_started', room: this.snapshot()});
    this.stopTimer();
    this.timer = setInterval(() => {
      if (Date.now() >= this.endsAt) {
        this.end();
        return;
      }
      this.broadcast({type: 'room_state', room: this.snapshot()});
    }, 2000);
  }

  end() {
    this.status = 'ended';
    this.stopTimer();
    const podium: PodiumEntry[] = [...this.players.values()]
      .sort((a, b) => b.score - a.score || b.kills - a.kills)
      .map((p, i) => ({
        rank: i + 1,
        playerId: p.id,
        name: p.name,
        team: p.team,
        kills: p.kills,
        deaths: p.deaths,
        score: p.score,
        tagCardId: p.tagCardId,
      }));
    this.broadcast({type: 'match_ended', room: this.snapshot(), podium});
  }

  updateLoadout(playerId: string, msg: Msg) {
    const p = this.players.get(playerId);
    if (!p) return;
    if (typeof msg.weapon_id === 'string') p.weaponId = msg.weapon_id;
    if (typeof msg.skin_id === 'string') p.skinId = msg.skin_id;
    if (typeof msg.tag_card_id === 'string') p.tagCardId = msg.tag_card_id;
    if (Array.isArray(msg.attachments)) p.attachments = msg.attachments as string[];
    if (msg.jersey_rgb) p.jerseyRgb = msg.jersey_rgb as PeerPlayer['jerseyRgb'];
    const stats = computeEffectiveStats(this.spec, p.weaponId, p.attachments, this.evenFooting);
    if (stats) {
      p.maxAmmo = stats.magSize;
      p.ammo = Math.min(p.ammo, stats.magSize);
    }
    this.broadcast({type: 'room_state', room: this.snapshot()});
  }

  fire(playerId: string, msg: Msg) {
    const shooter = this.players.get(playerId);
    if (!shooter || this.status !== 'active' || !shooter.alive) return;
    const stats = computeEffectiveStats(this.spec, shooter.weaponId, shooter.attachments, this.evenFooting);
    if (shooter.reloading || shooter.ammo <= 0) return;
    shooter.ammo = Math.max(0, shooter.ammo - 1);
    const seq = Number(msg.seq ?? 0);
    this.broadcast({type: 'shot_fired', shooter_id: playerId, weapon_id: shooter.weaponId, ammo_remaining: shooter.ammo, seq});

    const targetId = msg.target_player_id as string | null;
    if (!targetId) return;
    const target = this.players.get(targetId);
    if (!target || !target.alive) return;
    if (this.mode === 'teams' && target.team === shooter.team) return;

    const damage = Math.round(stats?.damage ?? 20);
    target.health = Math.max(0, target.health - damage);
    this.broadcast({
      type: 'player_hit',
      attacker_id: playerId,
      target_id: target.id,
      damage,
      target_health: target.health,
      clothing_similarity: 0,
      weapon_id: shooter.weaponId,
    });

    if (target.health <= 0) {
      target.alive = false;
      target.deaths += 1;
      shooter.kills += 1;
      shooter.score += 100;
      this.broadcast({
        type: 'player_tagged',
        attacker_id: playerId,
        attacker_name: shooter.name,
        target_id: target.id,
        target_name: target.name,
        weapon_id: shooter.weaponId,
        tag_card_id: shooter.tagCardId,
        respawn_delay_ms: RESPAWN_MS,
      });
      setTimeout(() => {
        const still = this.players.get(target.id);
        if (!still) return;
        still.alive = true;
        still.health = still.maxHealth;
        still.ammo = still.maxAmmo;
        still.reloading = false;
        this.broadcast({type: 'player_respawned', player_id: still.id, health: still.health, ammo: still.ammo});
      }, RESPAWN_MS);
    }
  }

  reload(playerId: string) {
    const p = this.players.get(playerId);
    if (!p || p.reloading) return;
    const stats = computeEffectiveStats(this.spec, p.weaponId, p.attachments, this.evenFooting);
    const reloadMs = stats?.reloadMs ?? 1800;
    p.reloading = true;
    this.broadcast({type: 'reload_started', player_id: playerId, reload_ms: reloadMs});
    setTimeout(() => {
      const still = this.players.get(playerId);
      if (!still) return;
      still.reloading = false;
      still.ammo = still.maxAmmo;
      this.broadcast({type: 'player_reloaded', player_id: playerId, ammo: still.ammo});
    }, reloadMs);
  }

  gadget(playerId: string, msg: Msg) {
    const p = this.players.get(playerId);
    if (!p) return;
    const targets = Array.isArray(msg.target_player_ids) ? (msg.target_player_ids as string[]) : [];
    this.broadcast({
      type: 'gadget_triggered',
      attacker_id: playerId,
      gadget_id: String(msg.gadget_id ?? 'cooldown_device'),
      affected_player_ids: targets,
      effect: String(msg.effect ?? 'ping'),
    });
  }

  ping(playerId: string, msg: Msg) {
    this.sendTo(playerId, {type: 'pong', client_time_ms: Number(msg.client_time_ms ?? Date.now()), server_time_ms: Date.now()});
  }

  handle(playerId: string, msg: Msg, connId: string | null) {
    switch (msg.type) {
      case 'create_room':
        this.create(playerId, msg, connId, randomRoomCode(this.spec.rules.squadCodeLength || 4));
        break;
      case 'join_room':
        this.join(playerId, msg, connId);
        break;
      case 'leave_room':
        this.leave(playerId);
        break;
      case 'start_match':
        this.start(playerId);
        break;
      case 'update_loadout':
        this.updateLoadout(playerId, msg);
        break;
      case 'fire':
        this.fire(playerId, msg);
        break;
      case 'reload':
        this.reload(playerId);
        break;
      case 'throw_gadget':
        this.gadget(playerId, msg);
        break;
      case 'ping':
        this.ping(playerId, msg);
        break;
      default:
        break;
    }
  }
}

/**
 * Drop-in replacement for SquadSocketClient that talks PeerJS instead of a WebSocket server.
 * Host-authoritative: the first player creates a room, everyone else joins by 4-letter code.
 */
export class PeerSquadClient {
  private peer: Peer | null = null;
  private role: 'none' | 'host' | 'guest' = 'none';
  private hub: HostHub | null = null;
  private hostPid = 'host';
  private conns = new Map<string, DataConnection>(); // playerId -> conn (host side)
  private hostConn: DataConnection | null = null; // guest side
  private roomCode: string | null = null;

  constructor(
    private onMessageCb: (msg: ServerMessage) => void,
    private onStateCb: (state: SockState) => void,
    private onStatusCb?: (line: string | null) => void
  ) {}

  private status(line: string | null) {
    this.onStatusCb?.(line);
  }

  connect(_baseUrl?: string) {
    // Nothing to dial yet: the broker is contacted when a room is created or joined.
    this.onStateCb('open');
  }

  isHost() {
    return this.role === 'host';
  }

  getRoomCode() {
    return this.roomCode;
  }

  send(payload: Record<string, unknown>) {
    const msg = payload as Msg;
    if (msg.type === 'create_room') {
      void this.startHost(msg);
      return;
    }
    if (msg.type === 'join_room') {
      void this.startGuest(String(msg.code ?? '').toUpperCase(), msg);
      return;
    }
    if (this.role === 'host') {
      this.hub?.handle(this.hostPid, msg, null);
      return;
    }
    if (this.role === 'guest') {
      if (this.hostConn?.open) this.hostConn.send(msg);
      else this.status('Host se connection band ho gaya. Dobara join karo.');
    }
  }

  private failLine(err: unknown) {
    const type = (err as {type?: string})?.type ?? '';
    if (type === 'peer-unavailable') return 'Room nahi mila. Code check karo, ya host ka phone offline hai.';
    if (type === 'unavailable-id') return 'Ye room code abhi busy hai. Dobara try karo.';
    if (type === 'network' || type === 'server-error' || type === 'socket-error')
      return 'PeerJS broker se connection nahi bana. Internet check karo, phir dobara.';
    if (type === 'browser-incompatible') return 'Ye browser WebRTC support nahi karta. Chrome par kholo.';
    return 'Connection nahi bana. Dobara try karo.';
  }

  private async startHost(msg: Msg) {
    this.role = 'host';
    this.hub = new HostHub(
      BUNDLED_SPEC,
      (pid, m) => this.deliver(pid, m),
      (m) => this.broadcast(m)
    );
    // Ask the hub for a code first, then register that code with the broker.
    const draft = randomRoomCode(BUNDLED_SPEC.rules.squadCodeLength || 4);
    this.roomCode = draft;
    const peer = new Peer(PEER_PREFIX + draft, {debug: 0});
    this.peer = peer;
    this.status('Room code ' + draft + ' broker par register ho raha hai...');

    peer.on('open', () => {
      this.status(null);
      this.onStateCb('open');
      this.hub!.create(this.hostPid, msg, 'host', draft);
    });
    peer.on('connection', (conn) => {
      const pid = `p_${Math.random().toString(36).slice(2, 8)}`;
      this.conns.set(pid, conn);
      conn.on('open', () => {
        this.conns.set(pid, conn);
      });
      conn.on('data', (raw) => {
        const data = raw as Msg;
        if (data && typeof data.type === 'string') this.hub?.handle(pid, data, pid);
      });
      conn.on('close', () => {
        this.conns.delete(pid);
        this.hub?.leave(pid);
      });
      conn.on('error', () => {
        this.conns.delete(pid);
        this.hub?.leave(pid);
      });
    });
    peer.on('error', (err) => {
      this.status(this.failLine(err));
      this.onStateCb('closed');
    });
    peer.on('disconnected', () => {
      this.status('Broker se connection toota, dobara jod raha hoon...');
      peer.reconnect();
    });
  }

  private async startGuest(code: string, msg: Msg) {
    if (!code || code.length !== 4) {
      this.status('4-letter room code daalo.');
      return;
    }
    this.role = 'guest';
    this.roomCode = code;
    const peer = new Peer({debug: 0});
    this.peer = peer;
    this.status('Room ' + code + ' se jud raha hoon...');

    peer.on('open', () => {
      const conn = peer.connect(PEER_PREFIX + code, {reliable: true});
      this.hostConn = conn;
      conn.on('open', () => {
        this.status(null);
        this.onStateCb('open');
        conn.send(msg);
      });
      conn.on('data', (raw) => {
        const data = raw as ServerMessage & {type: string};
        this.onMessageCb(data);
      });
      conn.on('close', () => {
        this.status('Host ne room band kar diya.');
        this.onStateCb('closed');
        this.onMessageCb({type: 'left_room'});
      });
      conn.on('error', () => {
        this.status('Connection me dikkat. Dobara join karo.');
      });
    });
    peer.on('error', (err) => {
      this.status(this.failLine(err));
      this.onStateCb('closed');
    });
  }

  private deliver(playerId: string, msg: ServerMessage) {
    if (playerId === this.hostPid) {
      this.onMessageCb(msg);
      return;
    }
    const conn = this.conns.get(playerId);
    if (conn?.open) conn.send(msg);
  }

  private broadcast(msg: ServerMessage) {
    this.onMessageCb(msg);
    for (const [pid, conn] of this.conns) {
      if (conn.open) conn.send(msg);
      else this.conns.delete(pid);
    }
  }

  disconnect() {
    try {
      this.hostConn?.close();
      for (const c of this.conns.values()) c.close();
      this.peer?.destroy();
    } catch {
      // ignore
    }
    this.hostConn = null;
    this.conns.clear();
    this.peer = null;
    this.hub = null;
    this.role = 'none';
    this.roomCode = null;
    this.onStateCb('closed');
  }
}
