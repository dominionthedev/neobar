#!/bin/sh
# Run the test suite. NVIM selects the binary.
#
# minimal_init has to be passed to PlenaryBustedDirectory as well as to -u:
# it runs each spec in a child Neovim, which otherwise loads your own config.
cd "$(dirname "$0")/.." || exit 1
exec "${NVIM:-nvim}" --headless -u tests/minimal_init.lua \
  -c "PlenaryBustedDirectory tests/neobar/ { minimal_init = 'tests/minimal_init.lua', timeout = 30000 }"
