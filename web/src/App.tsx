import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  Settings,
  ShieldCheck,
  SlidersHorizontal,
  Trophy,
  Users,
} from 'lucide-react';
import type {
  GameSpec,
  LeaderboardEntry,
  PodiumEntry,
  PublicRoomSummary,
  RoomSnapshot,
  ServerMessage,
} from './types/game';
import { BUNDLED_SPEC } from './services/spec';
import { loadProfile, saveProfile, xpToTier } from './services/profile';
import { soundEngine } from './services/audio';
import {fetchLeaderboard, submitLeaderboardScore} from './services/network';
import {PeerSquadClient} from './services/peer';
import { GunsmithView } from './components/GunsmithView';
import { SupplyDropsView } from './components/SupplyDropsView';
import { SquadLobbyView } from './components/SquadLobbyView';
import { ArArena } from './components/ArArena';
import { HudLayoutEditor } from './components/HudLayoutEditor';
import { cloneDefaultHudLayout } from './services/profile';
import { resolveQuality, TIERS } from './services/graphics';
import { BRAND } from './config/brand';
import { BrandLogo } from './components/BrandLogo';

type Tab = 'play' | 'gunsmith' | 'drops' | 'leaderboard' | 'settings';

function DroneIcon() {
  return (
    <svg viewBox="0 0 64 64" width="56" height="56" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round">
      <circle cx="32" cy="32" r="8" />
      <circle cx="32" cy="32" r="2.6" fill="currentColor" stroke="none" />
      <path d="M14 14l10 10M50 14L40 24M14 50l10-10M50 50L40 40" />
      <circle cx="12" cy="12" r="4" /><circle cx="52" cy="12" r="4" />
      <circle cx="12" cy="52" r="4" /><circle cx="52" cy="52" r="4" />
    </svg>
  );
}

function CrossIcon() {
  const blaster = 'M4 26h26v8h-9l-4 8h-9l4-8H4z';
  return (
    <svg viewBox="0 0 64 64" width="56" height="56" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinejoin="round">
      <g transform="rotate(38 32 34)"><path d={blaster} /></g>
      <g transform="rotate(-38 32 34)"><path d={blaster} /></g>
    </svg>
  );
}

function MaskIcon() {
  return (
    <svg viewBox="0 0 64 64" width="56" height="56" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinejoin="round">
      <path d="M10 20l10-6 10 6v12c0 8-6 12-10 14-4-2-10-6-10-14z" />
      <path d="M34 20l10-6 10 6v12c0 8-6 12-10 14-4-2-10-6-10-14z" />
      <path d="M15 26h4M21 26h2M39 26h4M45 26h2" />
    </svg>
  );
}

export const App: React.FC = () => {
  const [spec] = useState<GameSpec>(BUNDLED_SPEC);
  const [profile, setProfile] = useState(loadProfile);
  const [tab, setTab] = useState<Tab>('play');

  const [serverOnline, setServerOnline] = useState<'checking' | 'online' | 'offline'>('checking');
  const [wsState, setWsState] = useState<'connecting' | 'open' | 'closed'>('closed');
  const [room, setRoom] = useState<RoomSnapshot | null>(null);
  const [playerId, setPlayerId] = useState<string | null>(null);
  const [podium, setPodium] = useState<PodiumEntry[] | null>(null);
  const [lastMsg, setLastMsg] = useState<ServerMessage | null>(null);
  const [publicRooms] = useState<PublicRoomSummary[]>([]);
  const [leaderboard, setLeaderboard] = useState<LeaderboardEntry[]>([]);
  const [arenaMode, setArenaMode] = useState<'solo' | 'squad' | null>(null);
  const [showHudEditor, setShowHudEditor] = useState(false);

  const socketRef = useRef<PeerSquadClient | null>(null);
  const [peerLine, setPeerLine] = useState<string | null>(null);
  const playerIdRef = useRef<string | null>(null);
  playerIdRef.current = playerId;

  const updateProfile = useCallback(
    (next: typeof profile) => {
      setProfile(next);
      saveProfile(next);
      if (room?.status === 'lobby' && wsState === 'open' && socketRef.current) {
        const attachments = Object.values(next.selectedAttachments).filter((x): x is string =>
          Boolean(x)
        );
        socketRef.current.send({
          type: 'update_loadout',
          weapon_id: next.selectedWeaponId,
          attachments,
          skin_id: next.selectedSkinId,
          tag_card_id: next.selectedTagCardId,
          jersey_rgb: next.jerseyRgb,
        });
      }
    },
    [room?.status, wsState]
  );

  if (!socketRef.current) {
    socketRef.current = new PeerSquadClient(
      (msg) => {
        setLastMsg(msg);
        if (msg.type === 'welcome') {
          playerIdRef.current = msg.player_id;
          setPlayerId(msg.player_id);
          setRoom(msg.room);
          setPodium(null);
        } else if (msg.type === 'left_room') {
          setRoom(null);
          setPodium(null);
          setArenaMode(null);
        } else if (msg.type === 'room_state') {
          setRoom(msg.room);
        } else if (msg.type === 'match_started') {
          setRoom(msg.room);
          setPodium(null);
          setArenaMode('squad');
        } else if (msg.type === 'shot_fired') {
          setRoom((prev) =>
            prev
              ? {
                  ...prev,
                  players: prev.players.map((p) =>
                    p.id === msg.shooter_id ? { ...p, ammo: msg.ammo_remaining } : p
                  ),
                }
              : prev
          );
        } else if (msg.type === 'reload_started') {
          setRoom((prev) =>
            prev
              ? {
                  ...prev,
                  players: prev.players.map((p) =>
                    p.id === msg.player_id ? { ...p, reloading: true } : p
                  ),
                }
              : prev
          );
        } else if (msg.type === 'player_reloaded') {
          setRoom((prev) =>
            prev
              ? {
                  ...prev,
                  players: prev.players.map((p) =>
                    p.id === msg.player_id ? { ...p, reloading: false, ammo: msg.ammo } : p
                  ),
                }
              : prev
          );
        } else if (msg.type === 'player_hit') {
          setRoom((prev) =>
            prev
              ? {
                  ...prev,
                  players: prev.players.map((p) =>
                    p.id === msg.target_id
                      ? { ...p, health: msg.target_health, alive: msg.target_health > 0 }
                      : p
                  ),
                }
              : prev
          );
        } else if (msg.type === 'player_tagged') {
          setRoom((prev) =>
            prev
              ? {
                  ...prev,
                  players: prev.players.map((p) => {
                    if (p.id === msg.target_id) {
                      return { ...p, health: 0, alive: false, deaths: p.deaths + 1 };
                    }
                    if (p.id === msg.attacker_id) {
                      return { ...p, kills: p.kills + 1, score: p.score + 100 };
                    }
                    return p;
                  }),
                }
              : prev
          );
        } else if (msg.type === 'player_respawned') {
          setRoom((prev) =>
            prev
              ? {
                  ...prev,
                  players: prev.players.map((p) =>
                    p.id === msg.player_id
                      ? { ...p, alive: true, health: msg.health, ammo: msg.ammo, reloading: false }
                      : p
                  ),
                }
              : prev
          );
        } else if (msg.type === 'match_ended') {
          setRoom(msg.room);
          setPodium(msg.podium);
          setArenaMode(null);
          const me = msg.room.players.find((p) => p.id === playerIdRef.current);
          if (me && (me.kills > 0 || me.score > 0)) {
            const earnedCoins = Math.max(15, Math.round((me.score + me.kills * 40) / 8));
            const earnedXp = Math.max(25, Math.round(me.score / 5 + me.kills * 30));
            setProfile((prev) => {
              const next = {
                ...prev,
                xp: prev.xp + earnedXp,
                coins: prev.coins + earnedCoins,
              };
              saveProfile(next);
              return next;
            });
          }
        }
      },
      (state) => setWsState(state),
      (line) => setPeerLine(line)
    );
  }

  // Multiplayer runs over PeerJS (no server to check). Solo works offline.
  const refreshServerState = useCallback(async () => {
    setServerOnline('online');
  }, []);

  useEffect(() => {
    void refreshServerState();
  }, [refreshServerState]);

  useEffect(() => {
    soundEngine.prefetchAll();
    const unlock = () => soundEngine.unlock();
    window.addEventListener('pointerdown', unlock, { passive: true });
    return () => window.removeEventListener('pointerdown', unlock);
  }, []);

  const connectSocket = useCallback(() => {
    socketRef.current?.connect();
    void refreshServerState();
  }, [refreshServerState]);

  useEffect(() => {
    if (tab === 'play' && wsState === 'closed' && serverOnline === 'online') {
      socketRef.current?.connect();
    }
  }, [tab, wsState, serverOnline]);

  const tier = useMemo(() => xpToTier(profile.xp), [profile.xp]);

  const handleExitArena = async (summary?: {
    score: number;
    kills: number;
    waveReached: number;
  }) => {
    if (arenaMode === 'squad') {
      socketRef.current?.send({type: 'leave_room'});
    }
    setArenaMode(null);
    if (summary && (summary.score > 0 || summary.kills > 0)) {
      const earnedCoins = Math.max(10, Math.round(summary.score / 15));
      const earnedXp = Math.max(20, Math.round(summary.score / 10));
      updateProfile({
        ...profile,
        xp: profile.xp + earnedXp,
        coins: profile.coins + earnedCoins,
      });
      await submitLeaderboardScore(profile.serverBaseUrl, {
        playerName: profile.playerName,
        mode: 'solo',
        score: summary.score,
        waveReached: summary.waveReached,
        kills: summary.kills,
        weaponId: profile.selectedWeaponId,
      });
      const lb = await fetchLeaderboard(profile.serverBaseUrl);
      setLeaderboard(lb);
    }
  };

  if (arenaMode) {
    return (
      <ArArena
        mode={arenaMode}
        spec={spec}
        profile={profile}
        room={room}
        playerId={playerId}
        socket={socketRef.current}
        lastServerMessage={lastMsg}
        onUpdateProfile={updateProfile}
        onExit={handleExitArena}
      />
    );
  }

  return (
    <div className="app-shell">
      <header className="topbar">
        <div className="brand">
          <BrandLogo size={26} />
          <div>
            <strong>{BRAND.nameUpper}</strong>
            <small>{BRAND.taglineEn}</small>
          </div>
        </div>

        <div className="top-status">
          <span className="credits-chip" title="Credits">
            <b className="lcoin">L</b> {profile.coins}
          </span>
          <button
            className={`gear-btn ${tab === 'settings' ? 'active' : ''}`}
            aria-label="Settings"
            onClick={() => setTab('settings')}
          >
            <Settings size={17} />
          </button>
        </div>
      </header>

      <nav className="nav-tabs">
        <button className={tab === 'play' ? 'active' : ''} onClick={() => setTab('play')}>
          HOME
        </button>
        <button className={tab === 'gunsmith' ? 'active' : ''} onClick={() => setTab('gunsmith')}>
          BLASTERS
        </button>
        <button
          className={tab === 'leaderboard' ? 'active' : ''}
          onClick={() => {
            setTab('leaderboard');
            void refreshServerState();
          }}
        >
          STANDINGS
        </button>
        <button className={tab === 'drops' ? 'active' : ''} onClick={() => setTab('drops')}>
          STORE
        </button>
      </nav>

      {peerLine && (
        <div className="peer-line" role="status">
          <span className="dot" /> {peerLine}
        </div>
      )}

      <main className="main-content">
        {tab === 'play' && (
          <div className="play-stack">
            <section className="menu-head">
              <h1 className="menu-title">LASER TAG</h1>
              <p className="muted menu-sub">Aapka kamra, aapka arena.</p>
              <span className="menu-tier">TIER {tier} • {profile.xp} XP</span>
            </section>

            <div className="mode-cards">
              <button
                className="mode-card solo"
                onClick={() => {
                  const el = document.documentElement;
                  el.requestFullscreen?.().catch(() => {});
                  const orient = screen.orientation as unknown as { lock?: (m: string) => Promise<void> };
                  orient?.lock?.('landscape').catch(() => {});
                  setArenaMode('solo');
                }}
              >
                <span className="mode-art" aria-hidden="true"><DroneIcon /></span>
                <span className="mode-name">SOLO</span>
                <span className="mode-desc">Drone waves aur 7 bosses</span>
                <span className="mode-bar" />
              </button>

              <button
                className="mode-card ffa"
                onClick={() => document.getElementById('squad-panel')?.scrollIntoView({behavior: 'smooth', block: 'start'})}
              >
                <span className="mode-art" aria-hidden="true"><CrossIcon /></span>
                <span className="mode-name">FREE FOR ALL</span>
                <span className="mode-desc">4 player, har koi apna</span>
                <span className="mode-bar" />
              </button>

              <button
                className="mode-card teams"
                onClick={() => document.getElementById('squad-panel')?.scrollIntoView({behavior: 'smooth', block: 'start'})}
              >
                <span className="mode-art" aria-hidden="true"><MaskIcon /></span>
                <span className="mode-name">TEAMS</span>
                <span className="mode-desc">3 vs 3, room code se</span>
                <span className="mode-bar" />
              </button>
            </div>

            <div className="squad-anchor" id="squad-panel" />

            <SquadLobbyView
              profile={profile}
              wsState={wsState}
              room={room}
              playerId={playerId}
              podium={podium}
              publicRooms={publicRooms}
              socket={socketRef.current}
              onRefreshRooms={refreshServerState}
              onConnectWs={connectSocket}
              onLeaveRoom={() => {
                socketRef.current?.send({ type: 'leave_room' });
                setRoom(null);
                setPodium(null);
                setArenaMode(null);
                void refreshServerState();
              }}
              onClearPodium={() => {
                setPodium(null);
                setRoom(null);
              }}
            />
          </div>
        )}

        {tab === 'gunsmith' && (
          <GunsmithView spec={spec} profile={profile} onUpdateProfile={updateProfile} />
        )}

        {tab === 'drops' && (
          <SupplyDropsView spec={spec} profile={profile} onUpdateProfile={updateProfile} />
        )}

        {tab === 'leaderboard' && (
          <div className="panel">
            <div className="panel-head">
              <h2><Trophy size={18} /> Global Leaderboard</h2>
              <button className="chip" onClick={refreshServerState}>Refresh</button>
            </div>
            {leaderboard.length === 0 ? (
              <p className="muted">No scores recorded yet. Play Solo or Squad matches to set the first record!</p>
            ) : (
              <div className="lb-table">
                {leaderboard.map((entry, idx) => (
                  <div key={`${entry.playerName}_${idx}`} className="lb-row">
                    <div className="lb-left">
                      <span className="lb-rank">#{idx + 1}</span>
                      <strong>{entry.playerName}</strong>
                      <span className="badge">{entry.mode.toUpperCase()}</span>
                    </div>
                    <div className="lb-right">
                      <span>{entry.kills} Kills</span>
                      {entry.waveReached > 0 && <span>Wave {entry.waveReached}</span>}
                      <strong className="score-txt">{entry.score} PTS</strong>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        {tab === 'settings' && (
          <div className="settings-grid">
            <div className="panel">
              <h2><SlidersHorizontal size={18} /> Graphics</h2>
              <p className="muted" style={{fontSize: 13}}>
                Auto detected: <strong>{TIERS[resolveQuality(profile.graphicsMode).detected].label}</strong> — {resolveQuality(profile.graphicsMode).reason}
              </p>
              <div className="form-group">
                <label>Graphics mode (Auto default)</label>
                <select
                  value={profile.graphicsMode || 'auto'}
                  onChange={(e) =>
                    updateProfile({
                      ...profile,
                      graphicsMode: e.target.value as 'auto' | 'light' | 'medium' | 'high',
                    })
                  }
                >
                  <option value="auto">Auto (recommended)</option>
                  <option value="light">Light (2-3 GB RAM phones)</option>
                  <option value="medium">Medium</option>
                  <option value="high">High (flagship)</option>
                </select>
              </div>
              <p className="muted" style={{fontSize: 12}}>
                Light: pixel ratio 1.0, 85% render scale, no antialias, max 4 drones. Medium: 1.35 pixel ratio, 6 drones.
                High: 2.0 pixel ratio, shadows, 7 drones.
              </p>
            </div>
            <div className="panel">
              <h2><Users size={18} /> Operator Profile & Server</h2>
              <div className="form-group">
                <label>Callsign</label>
                <input
                  type="text"
                  maxLength={24}
                  value={profile.playerName}
                  onChange={(e) => updateProfile({ ...profile, playerName: e.target.value })}
                />
              </div>



              <div className="form-group">
                <label>Your Shirt / Jersey Color (for AR PvP Tag Verification)</label>
                <div className="jersey-presets">
                  {[
                    { name: 'Cyan', rgb: { r: 56, g: 189, b: 248 } },
                    { name: 'Gold', rgb: { r: 250, g: 204, b: 21 } },
                    { name: 'Crimson', rgb: { r: 239, g: 68, b: 68 } },
                    { name: 'Emerald', rgb: { r: 52, g: 211, b: 153 } },
                    { name: 'Black', rgb: { r: 24, g: 24, b: 27 } },
                    { name: 'White', rgb: { r: 241, g: 245, b: 249 } },
                  ].map((preset) => (
                    <button
                      key={preset.name}
                      className="chip"
                      onClick={() => updateProfile({ ...profile, jerseyRgb: preset.rgb })}
                    >
                      <span
                        className="swatch"
                        style={{
                          background: `rgb(${preset.rgb.r}, ${preset.rgb.g}, ${preset.rgb.b})`,
                        }}
                      />
                      {preset.name}
                    </button>
                  ))}
                </div>
              </div>
            </div>

            <div className="panel">
              <h2><ShieldCheck size={18} /> AR Safety & Accessibility</h2>
              <label className="toggle-line">
                <input
                  type="checkbox"
                  checked={profile.hideFlashes}
                  onChange={(e) => updateProfile({ ...profile, hideFlashes: e.target.checked })}
                />
                <span>Hide Flashbang & Damage Flashes</span>
              </label>
              <label className="toggle-line">
                <input
                  type="checkbox"
                  checked={profile.hapticsEnabled}
                  onChange={(e) =>
                    updateProfile({ ...profile, hapticsEnabled: e.target.checked })
                  }
                />
                <span>Vibration Haptics on Fire</span>
              </label>
              <div className="safety-box">
                <p><strong>Speed Lock:</strong> {spec.rules.safety.speedLockMetersPerSec} m/s movement lock</p>
                <p><strong>Low-Light Guard:</strong> Luma threshold {spec.rules.safety.lowLightLumaThreshold}</p>
                <p><strong>Privacy:</strong> No camera video leaves your device — only RGB color samples & confidence scores are transmitted.</p>
              </div>
            </div>

            <div className="panel" style={{ gridColumn: '1 / -1' }}>
              <div className="panel-head">
                <div>
                  <h2><SlidersHorizontal size={18} /> Custom AR HUD Buttons</h2>
                  <p className="muted">
                    Drag & resize FIRE, RELOAD, AIM, TECH, and Health/Ammo anywhere on screen to match your grip.
                  </p>
                </div>
                <div className="row-actions">
                  {profile.hudCustomized && (
                    <span className="tier-pill">CUSTOM LAYOUT ACTIVE</span>
                  )}
                  <button
                    className="btn-primary"
                    onClick={() => setShowHudEditor((v) => !v)}
                  >
                    <SlidersHorizontal size={15} /> {showHudEditor ? 'Close Editor' : 'Customize HUD Buttons'}
                  </button>
                </div>
              </div>

              {showHudEditor && (
                <HudLayoutEditor
                  initialLayout={profile.hudLayout || cloneDefaultHudLayout()}
                  onSave={(hudLayout, hudCustomized) => {
                    updateProfile({ ...profile, hudLayout, hudCustomized });
                    setShowHudEditor(false);
                  }}
                  onClose={() => setShowHudEditor(false)}
                />
              )}
            </div>
          </div>
        )}
      </main>
    </div>
  );
};
