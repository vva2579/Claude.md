# UI playtest bench (artifact page)

`index.html` is the grading page: it runs each result's real Luau script live
in the browser (Luau WASM + `../_emulator/mock.luau` + `renderer.js`), maps
mouse hover/press/click/wheel to Roblox input signals, and saves Looks /
Functionality grades to the artifact database (`grades/UI-01-rN`).
Published at https://claude.ai/artifact/KAXhP57pN4y2n5fTNrWJBb (private to the owner).
The Luau runtime files are published with raw control bytes escaped as \xHH
(the publisher rejects them); behaviour is identical.
