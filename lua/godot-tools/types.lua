---@meta
error "requiring a meta file is a bug"

---@class gdtools.Command
---@field fn fun(ctx: gdtools.Command.Context) function to run
---@field nargs integer number of required arguments
---@field complete ((fun(args: string[]): string[])|string[])? command line completion function or list

---@class gdtools.Command.Context
---@field cmd string
---@field args string[]

--- These mirror godot-tools.pick.<backend> module names, and must be kept in sync
---@alias gdtools.Pick.Backend "telescope"|"snacks"|"fzf-lua"|"mini"|"select"|"auto"

---@class gdtools.Resource
---@field type string
---@field format integer
---@field uid string
---@field values gdtools.Resource.Value[]
---@field sub_resources gdtools.SubResource

---@class gdtools.Resource.Ref
---@field uid? string # godot uid
---@field path? string # godot res path

---@class gdtools.SubResource
---@field type string
---@field id string
---@field values gdtools.Resource.Value[]

---@class gdtools.ExtResource
---@field type string
---@field uid string
---@field path string
---@field id string

---@class gdtools.Scene
---@field uid string
---@field format integer
---@field ext_resources gdtools.ExtResource[]
---@field sub_resources gdtools.SubResource[]
---@field nodes gdtools.Node[]
---@field conns gdtools.SignalCon[]

---@class gdtools.Node
---@field name string
---@field type string?
---@field parent string?
---@field unique_id integer
---@field instance gdtools.Variant.Call
---@field values gdtools.Resource.Value[]

---@class gdtools.SignalCon
---@field signal string
---@field from string
---@field to string
---@field method string

---@alias gdtools.GodotConfig table<string, gdtools.Variant>

---@alias gdtools.Resource.Value table<string, gdtools.Variant>

---@alias gdtools.Variant
---| number
---| string
---| boolean
---| gdtools.Variant.Call
---| gdtools.Variant.StringName
---| gdtools.Variant.Array
---| gdtools.Variant.Dict
---| gdtools.Variant.Object
---| gdtools.Variant.Null

---@alias gdtools.Variant.Call { _tag: "call", cons: string, args: gdtools.Variant[] }
---@alias gdtools.Variant.StringName { _tag: "stringname", str: string }
---@alias gdtools.Variant.Array { _tag: "array", data: gdtools.Variant[] }
---@alias gdtools.Variant.Dict { _tag: "dict", data: { gdtools.Variant, gdtools.Variant}[] }
---@alias gdtools.Variant.Null { _tag: "null" }
---@alias gdtools.Variant.Object { _tag: "object", class: string, data: { gdtools.Variant, gdtools.Variant}[] }
