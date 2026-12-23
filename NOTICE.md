# Notices

ChamChat is a modified version of [SimpleX Chat](https://github.com/simplex-chat/simplex-chat), copyright SimpleX Chat Ltd and its contributors, released under the [GNU Affero General Public License v3](LICENSE). ChamChat's changes are released under the same licence. The software comes with no warranty.

- **Based on:** SimpleX Chat v7.1.10, commit [3d1abbb](https://github.com/simplex-chat/simplex-chat/commit/3d1abbbb916dc742f3fec82fe2901d813be73a40). The `upstream` branch holds that source.
- **Changed since December 2026:** the name, logo, icons, colours, wallpapers, app ID and data folders; SimpleX's updater, fundraising, badge sales and support links are switched off; a place for ChamChat's servers was added. `git diff upstream main` shows every change.
- **Not changed:** the chat core (`src/`). Builds use the core from SimpleX's own release of the same version, see [fetch-core.sh](scripts/chamchat/fetch-core.sh).

ChamChat is compatible with the SimpleX network. It is not made, sponsored or endorsed by SimpleX Chat Ltd. "SimpleX" and "SimpleX Chat" are trademarks of SimpleX Chat Ltd, see their [trademark policy](docs/TRADEMARK.md).

SimpleX's artwork is not covered by the AGPL and is not in this repository. The logo, icons and wallpapers here are drawn by [make-brand-assets.py](scripts/chamchat/make-brand-assets.py). The Material icons are by Google, under the Apache License 2.0. The Inter font is under the SIL Open Font License 1.1.
