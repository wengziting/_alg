## 使用[claude](https://claude.ai/share/2c9e8330-abde-4715-93b0-c1d2d301f13a)

## LeanProject — Lean 4(v4.15.0,僅用核心庫,不需 Mathlib)

Build: `lake build` (everything), `lake exe cryptotest < input` (crypto cross-check).
All sources are `sorry`-free.

## Lambda/ — 無型別 λ 演算(從零重做)
* `Basic.lean`      de Bruijn terms, renaming/parallel substitution, substitution lemmas
                    (`ren_ren`, `ren_sub`, `sub_ren`, `sub_sub`, `inst_sub`), β-reduction, `Star`.
* `Confluence.lean` parallel reduction + Takahashi's complete development `cd`;
                    **`church_rosser : Red a b → Red a c → ∃ d, Red b d ∧ Red c d`**.
* `Church.lean`     verified normal-order evaluator (`step_sound`, `red_evalN`),
                    Church numerals, `2+3 ↠ 5`, `3×4 ↠ 12`, `2^3 = 8`,
                    Y combinator: `Y f` and `f (Y f)` have a common reduct.

## 2. Hilbert/ — Hilbert 幾何基礎(平面)
* `Axioms.lean`   Groups I (incidence), II (order incl. Pasch), III (congruence incl. SAS),
                  IV (Playfair), V.1 (Archimedes) as type classes `Incidence/Order/CongruenceGeometry`.
* `Theorems.lean` Group I basics; every line has 3 points; **`exists_between`**
                  (Hilbert's Theorem 3, via II.2 + II.3 + Pasch); segment congruence is an
                  equivalence; **`isosceles_base_angles`** (Pons asinorum via SAS);
                  `parallel_trans` from Playfair.
Not formalised: space axioms I.4–I.8, angle-transport part of III.4, Dedekind completeness V.2.

## 3.Crypto/ — leanai(https://github.com/ccc-lean/leanai)的 crypto 子專案
Pure-Lean SHA-1, SHA-256, HMAC (generic), hex, Base64 encode/decode.
`CryptoTest.lean` + Python `hashlib`/`hmac`/`base64`: 151 test messages, 0 mismatches.
