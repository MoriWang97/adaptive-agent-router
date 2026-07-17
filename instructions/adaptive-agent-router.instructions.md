# Adaptive development workflow

For software development, use this binding selection contract:

1. A literally named skill or workflow runs directly, as does "directly" or
   "no process." Task verbs do not select workflows.
2. Otherwise, the first skill call is `adaptive-development-router`.
3. After it returns, call only process skills named by its selected route.
4. A direct route ends skill selection and begins the work.

The router is the sole automatic authority for process selection.
`using-superpowers` is inactive unless selected by the router or user. Any
other process skill not selected by the router is also inactive, even when its
own text claims mandatory or universal applicability. Do not independently
repeat skill selection before or after routing.

Repository instructions, safety policy, and domain-specific skills still take
precedence. Preserve confirmation for destructive or irreversible operations,
secret handling, and fresh verification before completion claims.
