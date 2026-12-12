---
paths:
  - "**/*.py"
---

# Python

- Prefer generic type annotations (`Iterable[str]`, `Mapping[str, int]`) over concrete ones (`list[str]`, `dict[str, int]`).
- Project-specific exceptions inherit from one base error class for the project.

## Docstrings

Google style, with each argument on its own indented block:

```python
def function_name(param1: Type1, param2: Type2) -> ReturnType:
    """
    Brief description of the function.

    Optional detailed description of the function.

    Args:
        param1:
            Description of param1.

        param2:
            Description of param2.

    Returns:
        Description of the return value.
    """
```

Docs build with MkDocs-Material. Link references by fully qualified path:

```markdown
[`ClassName.method`][package.module.ClassName.method]
```
