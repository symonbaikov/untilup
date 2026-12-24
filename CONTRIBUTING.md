# Taking part

**Found a mistake, or something about privacy that looks wrong?** Open an issue. Say which iPhone and which iOS, what you did, and what happened.
Please no pictures of yourself: words are enough.

**Want to change code?** Open an issue first, so nobody works for nothing. Then:

- `tools/test.sh` has to pass.
- New text needs all ten languages in `ios/App/Localizable.xcstrings`. `tools/strings.py` tells what is missing.
- Colours and sizes come from `tools/design/tokens.json`, not from the code.
- A published database step (`schema-v*.sql`) is never edited. Add the next one.

**One thing about the licence.** The terms of the App Store and the GNU General Public License do not go together well. By sending a change you agree that it
is under the GPL, version 3, and that Symon Baikov may also publish it with the app under other terms, such as those of the App Store.
You keep your copyright.
