--!strict

export type Status = "idle" | "cloning" | "applying"

export type State = {
  shaders: { string },
  selected: string?,
  duration: string,
  curve: string,
  curves: { string },
  status: Status,
  errorMsg: string?,
  applied: string?,
}

export type Handlers = {
  select: (name: string) -> (),
  fetch: () -> (),
  apply: () -> (),
  close: () -> (),
  setDuration: (v: string) -> (),
  setCurve: (v: string) -> (),
}

return {}
