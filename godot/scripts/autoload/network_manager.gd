extends Node
## LAN multiplayer lifecycle. Phase 5 work: nothing here fakes a connection.

signal state_changed(state: String)

enum State { OFFLINE, HOSTING, JOINING, CONNECTED }

const IMPLEMENTED := false
const NOT_READY_NOTE := "LAN multiplayer is planned for Phase 5 and is not implemented yet."

var state: State = State.OFFLINE

func is_available() -> bool:
	return IMPLEMENTED

func note() -> String:
	return NOT_READY_NOTE

func host_room(_room_name: String) -> bool:
	if not IMPLEMENTED:
		state = State.OFFLINE
		state_changed.emit("offline")
		return false
	return true

func join_ip(_ip: String, _port: int) -> bool:
	if not IMPLEMENTED:
		return false
	return true
