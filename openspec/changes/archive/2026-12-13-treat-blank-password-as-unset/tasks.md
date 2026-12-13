# Tasks

## 1. Add-on
- [x] 1.1 init-paseo.sh treats a password option of only whitespace as empty and logs a warning without the value
- [x] 1.2 DOCS.md Remote access: a password of only spaces counts as none
- [x] 1.3 CHANGELOG line for users who set a blank password

## 2. Tests
- [x] 2.1 direct-port case D (password of spaces and U+00A0, port mapped): warnings, no blank PASEO_PASSWORD, :6767 closed to other hosts, ingress /api/status 200
- [x] 2.2 Negative check: case D fails with the old init-paseo.sh on the 0.21.2 image
- [x] 2.3 shellcheck, direct-port suite passes
