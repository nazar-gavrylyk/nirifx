--!strict

export type Status = "idle" | "cloning" | "applying"

export type Mode = "open" | "close" | "both"

export type Slot = { shader: string, duration: string, curve: string }

export type State = {
  shaders: { string },
  selected: string?,
  mode: Mode,
  openDur: string,
  openCurve: string,
  closeDur: string,
  closeCurve: string,
  curves: { string },
  status: Status,
  errorMsg: string?,
  applied: { open: Slot?, close: Slot? },
  favorites: { [string]: boolean? },
}

export type Handlers = {
  select: (name: string) -> (),
  fetch: () -> (),
  apply: () -> (),
  clear: () -> (),
  close: () -> (),
  setMode: (m: string) -> (),
  setOpenDur: (v: string) -> (),
  setOpenCurve: (index: string, text: string) -> (),
  setCloseDur: (v: string) -> (),
  setCloseCurve: (index: string, text: string) -> (),
  toggleFavorite: (name: string) -> (),
}

return {}
