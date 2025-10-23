#!/usr/bin/env python3
import re
import sys
import argparse

def parse_simple_kdl_to_dict(text):
    """Parses a simple, nested KDL-like file into a dictionary."""
    data = {}
    stack = [(data, -1)]  # (current_dict, indent_level)
    
    text = re.sub(r'//.*', '', text)
    lines = text.splitlines()

    for line in lines:
        stripped_line = line.strip()
        if not stripped_line:
            continue

        indent_level = len(line) - len(line.lstrip(' '))

        while indent_level <= stack[-1][1]:
            stack.pop()

        if stripped_line.endswith('{'):
            key = stripped_line[:-1].strip()
            new_dict = {}
            stack[-1][0][key] = new_dict
            stack.append((new_dict, indent_level))
        else:
            parts = stripped_line.split(None, 1)
            if len(parts) == 2:
                key, value = parts
                stack[-1][0][key] = value.strip('"')
    return data

def main():
    parser = argparse.ArgumentParser(
        description="Safely update a KDL config file with values from another."
    )
    parser.add_argument("base_file", help="Path to the base config file to update.")
    parser.add_argument("update_file", help="Path to the file with update values.")
    args = parser.parse_args()

    try:
        with open(args.base_file, 'r') as f:
            base_lines = f.readlines()
    except FileNotFoundError:
        print(f"Error: Base file not found at {args.base_file}", file=sys.stderr)
        sys.exit(1)

    try:
        with open(args.update_file, 'r') as f:
            update_text = f.read()
    except FileNotFoundError:
        print(f"Error: Update file not found at {args.update_file}", file=sys.stderr)
        sys.exit(1)

    update_data = parse_simple_kdl_to_dict(update_text)
    new_config_lines = []
    context_stack = []

    def get_update_value(path, key):
        temp_dict = update_data
        try:
            for p in path:
                temp_dict = temp_dict[p]
            return temp_dict.get(key)
        except (KeyError, TypeError):
            return None

    for line in base_lines:
        stripped_line = line.strip()

        if stripped_line.endswith('{'):
            block_name = stripped_line[:-1].strip()
            context_stack.append(block_name)
            new_config_lines.append(line)
            continue
        elif stripped_line == '}':
            if context_stack:
                context_stack.pop()
            new_config_lines.append(line)
            continue

        parts = stripped_line.split(None, 1)
        if len(parts) == 2:
            key, old_value_str = parts
            new_value = get_update_value(context_stack, key)

            if new_value is not None:
                # A value needs to be updated.                
                # Check if the original value was quoted.
                if old_value_str.startswith('"') and old_value_str.endswith('"'):
                    formatted_new_value = f'"{new_value}"'
                else:
                    formatted_new_value = new_value
                
                # Replace only the value part of the line to preserve spacing.
                # This is safer than rebuilding the whole line.
                new_line = line.replace(old_value_str, formatted_new_value, 1)
                new_config_lines.append(new_line)
            else:
                # No update needed, keep the original line.
                new_config_lines.append(line)
        else:
            # Not a simple key-value line, or an empty line. Keep it.
            new_config_lines.append(line)

    sys.stdout.write("".join(new_config_lines))

if __name__ == "__main__":
    main()
