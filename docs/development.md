# Development

`make help` lists every target and variable. What you need: the Connect IQ SDK, with the device
definitions of the products in `manifest.xml`; the developer key beside the repository, in
`../garmin-keys/developer_key`, or named with `DEV_KEY=`; Git LFS; Python 3.

## Build and run

| Command | Does |
|:--|:--|
| `make build` | the development build; `EDITION=lite` or `EDITION=premium` for a store one |
| `make run` | builds it and loads it into the simulator |
| `make sideload` | builds it for the watch on the USB cable and installs it (`brew install libmtp`) |
| `make export EDITION=lite` | the store bundle; refused while the product has no name |

## Test

| Command | Checks |
|:--|:--|
| `make test` | the unit tests, in the simulator; one run for each `EDITION` |
| `make check` | manifests, tools and help; needs no SDK |
| `make check-lite` | Lite's release binary is the same without the other builds' files |
| `make check-mip`, `make check-icons` | what is generated into `monkey.jungle` is current |

## How the code is laid out

`source/` is what both editions share and all of what Lite has. `premium/` and `dev/` are never in
Lite. What differs between the builds is behind the `Edition` module: each build compiles its own.
A shared file never has a `(:premium)` or `(:dev)` member: a choice made by `Edition` is one the
development build's switch can reach.
