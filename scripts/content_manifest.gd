extends RefCounted

static func read(path: String) -> Variant:
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        push_error("Cannot open content manifest %s (%s)" % [path, error_string(FileAccess.get_open_error())])
        return null
    var json := JSON.new()
    if json.parse(file.get_as_text()) != OK:
        push_error("Invalid content manifest %s:%d (%s)" % [path, json.get_error_line(), json.get_error_message()])
        return null
    return json.data
