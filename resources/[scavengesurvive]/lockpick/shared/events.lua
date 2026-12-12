-- client to server (handlers registered with net.handler)
addEvent("lockpickActed", true) -- seq, "tension" | "lift" | "release", value
addEvent("lockpickLeft", true)
addEvent("lockforceActed", true) -- seq, "blow" | "twist", value
addEvent("lockwiresActed", true) -- seq, wire a, wire b (hotwiring: touch them) or seq, wire (putting back: pull it)
-- server to client
addEvent("lockpickStarted", true) -- title, tool, state
addEvent("lockpickFelt", true) -- seq, feel, pin, notch, stepMs, creak, hint
addEvent("lockpickEnded", true) -- result, code
addEvent("lockforceStarted", true) -- title, params, phase, extra
addEvent("lockforceFelt", true) -- feel, depth, twisted (0..1), slips
addEvent("lockwiresStarted", true) -- title, mode, wires { colour, dead }, joined, fuses
addEvent("lockwiresFelt", true) -- feel, a, b, sparks, joined, dash
addEvent("lockpickNoiseMade", true) -- x, y, z, sound, reach (to the players near someone at work)
addEvent("toastShown", true) -- handled by items

-- client-local
addEvent("chatInputChanged", false) -- the web chat's input opened (true) or closed: lib typing
