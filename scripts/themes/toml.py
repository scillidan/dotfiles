"""Rewrite keys of a TOML table in place, keeping comments and line endings."""

import re


def set_keys(text, section, values):
    newline = "\r\n" if "\r\n" in text else "\n"
    lines = text.splitlines()
    header = None
    end = len(lines)
    for index, line in enumerate(lines):
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            if header is not None:
                end = index
                break
            if stripped.lower() == f"[{section.lower()}]":
                header = index
    if header is None:
        joined = newline.join(lines).rstrip()
        block = "".join(f'{key} = "{value}"{newline}' for key, value in values.items())
        return f"{joined}{newline}{newline}[{section}]{newline}{block}"
    pending = dict(values)
    body = []
    last = 0
    for line in lines[header + 1 : end]:
        match = re.match(r"(\s*)([A-Za-z0-9_.-]+)\s*=", line)
        if match and match.group(2) in pending:
            key = match.group(2)
            body.append(f'{match.group(1)}{key} = "{pending.pop(key)}"')
            last = len(body)
        else:
            body.append(line)
    body[last:last] = [f'{key} = "{value}"' for key, value in pending.items()]
    return newline.join(lines[: header + 1] + body + lines[end:]).rstrip() + newline
