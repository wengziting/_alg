[claude](https://claude.ai/share/e456aa33-8ac6-4b00-8df9-6621901be53d)
## Lean 是什麼

Lean 是**證明助理**，同時也是程式語言。它本身不限定題目：只要能精確表達的數學命題，都可以寫成程式碼來證明，再由電腦檢查證明是否正確。

可以證明的東西包括：

- 數學定理（邏輯、集合、代數、數論、幾何、微積分、機率）
- 程式的正確性（例如排序演算法確實會排好）

### Curry-Howard 對應：命題即型別，證明即程式

| 數學 | Lean |
| --- | --- |
| 一個命題 | 一個型別 |
| 命題的證明 | 屬於該型別的一個值 |
| p → q | 從 p 到 q 的函數 |
| ¬p | p → False（也是函數） |
| p ∧ q | 兩個證明打包成一組 `⟨a, b⟩`（型別 `And`） |
| p ∨ q | `Or.inl a` 或 `Or.inr b` |
| ∀ x, P x | 一個函數，輸入 x，輸出 P x 的證明 |
| ∃ x, P x | 一個見證者 x 加上 P x 的證明 |

只要程式通過型別檢查，證明就正確。

---

## ¬ 與 → 都是函數

看懂 Lean 證明的關鍵只有一句話：

> **在 Lean 裡，「否定 ¬」和「蘊含 →」其實都是函數。**

- `¬ p` 的真正意思是 `p → False`：一台機器，餵給它 p 的證明，它吐出矛盾。
- `¬ ¬ p` 是 `(¬ p) → False`，展開為 `((p → False) → False)`。
- Lean core 裡的定義：`def Not : Prop → Prop := fun a => a → False`

### 四種「造出一個值」的語法

| 語法 | 產生什麼 | 型別 | 例子 |
| --- | --- | --- | --- |
| `⟨a, b⟩` | 把兩個證明打包 | `And a b` | `⟨h.right, h.left⟩` |
| `⟨a, b, c⟩` | 巢狀打包 | `a ∧ (b ∧ c)` | `⟨h.left.left, h.left.right, h.right⟩` |
| `fun x => e` | 函數，x 是新綁定的變數 | `A → B` | `fun hp => hn hp` |
| `?_` | 一個稍後再填的洞 | 由上下文推斷 | `refine by_contra fun hn => h ?_` |

### 三個必須記住的事實

1. **And 有投影** `.left` / `.right`，所以可以直接拆箱。
2. **Or 沒有投影**，只能用 `cases` 或 `.elim` 拆開。
3. **Exists 也沒有可用的投影**，取出見證者要寫 `Exists.elim hx fun x hp => ...`。

另外：當 Lean 推導函數的參數型別時，`Not` 會被展開。所以在 `fun h hn => hn h` 這類寫法裡，`hn` 的型別往往是展開形式 `¬ p`，而不是 `¬ ¬ p`。

---

## 唯一公理

```lean
set_option autoImplicit false
universe u
namespace Minilib

axiom em (p : Prop) : p ∨ ¬ p
```

| 指令 | 作用 |
| --- | --- |
| `set_option autoImplicit false` | 關閉隱式參數自動補齊。寫錯字會直接編譯失敗，不會被悄悄綁成預設型別，是這個庫的工程紀律。 |
| `universe u` | 宣告宇宙層變數，使後面 `{α : Sort u}` 的量化定理對任意宇宙層成立。 |
| `namespace Minilib` | 所有名稱放在 `Minilib` 之下，避免與 Mathlib 撞名。 |
| `axiom em` | **本層唯一公理：排中律**。其餘全部是定理。 |

補充：

- `em` 的參數 `p` 是**顯式**的，所以使用時要寫 `em p`。
- Lean 的 `Prop` 本身是直覺主義的；加入排中律後，所有經典推理都能由它推導，不需要選擇公理。
- 對照：Lean 內建的 `Classical.em` 依賴 `propext`、`Classical.choice`、`Quot.sound` 三條；本庫自備的 `em` 只依賴它自己。

---

## 逐個定理說明

### 5.1 `by_contra`：反證法

```lean
theorem by_contra {p : Prop} (h : ¬ p → False) : p := by
  cases em p with
  | inl hp  => exact hp
  | inr hnp => exact absurd hnp h
```

數學敘述：假設 ¬p 能導出矛盾。由排中律，p 或 ¬p。若 p 成立則得證；若 ¬p 成立，與假設結合得矛盾，由爆炸原理推出 p。

變數綁定：

| 變數 | 誰綁定 | 型別 | 去哪 |
| --- | --- | --- | --- |
| `p` | `{p : Prop}` 隱式參數 | `Prop` | 送進 `em p` |
| `h` | 外部假設 | `¬ p → False`（即 `¬¬p`） | 餵給 `absurd` |
| `hp` | `inl` 分支 | `p` | `exact hp` 直接交差 |
| `hnp` | `inr` 分支 | `¬ p` | 與 `h` 一起餵給 `absurd` |

`absurd : (a : Prop) → ¬ a → b`，給它 a 與 ¬a，就能得到任意 b。這裡取 `a := ¬ p`，所以 `absurd hnp h : p`。

### `dne`：雙重否定消去

```lean
theorem dne {p : Prop} (h : ¬ ¬ p) : p := by
  refine by_contra fun hn => h ?_
  exact fun hp => hn hp
```

- 第 1 行呼叫 `by_contra`，留下一個洞 `?_`，它必須是 `¬ p`。
- 第 2 行用 `fun hp => hn hp` 補上，型別 `p → False`。
- 等價的單行寫法：`exact by_contra (fun hn => h (fun hp => hn hp))`。

`by_contra` 與 `dne` 的敘述其實完全相同，`dne` 只是把 `by_contra` 的組裝過程攤開，讓讀者看到 ¬ 拆成函數的樣子。

### `not_not`：雙重否定等價

```lean
theorem not_not {p : Prop} : ¬ ¬ p ↔ p := ⟨dne, fun h hn => hn h⟩
```

- (⇒) 直接用 `dne`。
- (⇐) 設 `h : p`。目標 `¬¬p` 展開成 `(¬p) → False`，所以 `hn : ¬ p`，`hn h : False`。

### `imp_refl`、`imp_trans`：蘊含的基本性質

```lean
theorem imp_refl (p : Prop) : p → p := id

theorem imp_trans {p q r : Prop} (h1 : p → q) (h2 : q → r) : p → r :=
  fun hp => h2 (h1 hp)
```

資料流是一條直線：`hp → h1 → q → h2 → r`。`imp_trans` 是所有「把證明串起來」的模板，後面的 `contraposition`、`not_imp` 都是它的變體。注意 `imp_refl` 的 `p` 是顯式參數，呼叫要寫 `imp_refl p`。

###  `and_comm`、`and_assoc`、`or_comm`、`or_assoc`

- `and_comm`：兩個函數長得一樣，但綁定的是**兩個不同的 `h`**。第一個 `h : p ∧ q`，第二個 `h : q ∧ p`，方向相反。
- `and_assoc`：用 `.left.left`、`.left.right`、`.right` 拆箱，兩行搞定。
- `or_comm`：直接用 `Or.symm`。
- `or_assoc`：**特別長**，因為 Or 沒有投影，必須用 `cases` 拆開 `inl` / `inr`，遇到巢狀析取還要再 `cases` 一次。

遮蔽現象：`or_assoc` 在正向與反向兩個方向使用完全相同的名字 `h`、`h1`、`hp`、`hq`、`hr`，但型別不同（正向 `h : (p ∨ q) ∨ r`，反向 `h : p ∨ (q ∨ r)`）。要靠位置與型別分辨。

###  德摩根律

**`demorgan_or`（不需要 em）**

```lean
theorem demorgan_or {p q : Prop} : ¬ (p ∨ q) ↔ ¬ p ∧ ¬ q
```

- 正向：給定 `h : ¬ (p ∨ q)`，造出 `¬ p`（`fun hp => h (Or.inl hp)`）與 `¬ q`（`fun hq => h (Or.inr hq)`），打包成 `And`。
- 反向：給定 `h : ¬p ∧ ¬q` 與 `hpq : p ∨ q`，`cases hpq`，分別用 `h.left`、`h.right` 產生矛盾。

**`demorgan_and`（需要 em）**

```lean
theorem demorgan_and {p q : Prop} : ¬ (p ∧ q) ↔ ¬ p ∨ ¬ q
```

正向的資料流：

1. 對 `¬ p` 用排中律，得 `¬ p ∨ ¬ ¬ p`。
2. `inl hnp : ¬ p`：目標是 `¬ p ∨ ¬ q`，直接 `Or.inl hnp`。
3. `inr hnp : ¬ ¬ p`：要自己造 `¬ q`，也就是 `fun hq => ...`。用 `dne` 從 `hnp` 得到 `p`，與 `hq` 打包成 `⟨p, q⟩`，餵給 `h` 得到 `False`。

為什麼需要 em：直覺主義下，從「p 與 q 不可能同時成立」推不出「p 假或 q 假」。必須先對 `¬ p` 做排中律分割，才知道往哪邊走。

### `contraposition`：逆否命題

```lean
theorem contraposition {p q : Prop} (h : p → q) : ¬ q → ¬ p :=
  fun hnq hp => hnq (h hp)
```

資料流：`hp : p → h → q → hnq → False`。它只是把 `p → q` 這個函數「反過來用」，沒有任何選擇，所以**不需要 em**。

###  `not_imp` 與 `not_false_iff_true`

**`not_imp`（需要 em）**：`¬ (p → q) ↔ p ∧ ¬ q`

- 正向用兩個 `have`：
  - `hp : p := dne fun hnp => h fun hp2 => absurd hp2 hnp`。p 是本定理**自己造出來的**，這正是需要排中律的地方。
  - `hnq : ¬ q := fun hq => h fun _ => hq`。若有 `q`，常數函數 `fun _ => hq` 就是一個 `p → q`，餵給 `h` 即爆。
- 反向：`h : p ∧ ¬q`，`hi : p → q`，`h.right (hi h.left)` 得 `False`。

**`not_false_iff_true`**：`(¬ p → False) ↔ p`。正向直接用 `by_contra`，反向用 `absurd`。它其實是 `not_not` 的換句話說。

### 量詞定理

**`forall_and_distrib`**：`(∀ x, P x ∧ Q x) ↔ (∀ x, P x) ∧ (∀ x, Q x)`

- 型別參數 `α : Sort u`（不是 `Type u`），因為 `Sort u` 允許 α 本身是命題，量化更有彈性。
- 正向需要**兩個獨立的 x**（分別給出兩個 ∀）；反向只需要**一個 x**（要同時滿足兩個 ∀）。這是 ∀ 對 ∧ 分配的關鍵。

**`and_or_distrib_left`、`or_and_distrib_left`**：合取對析取、析取對合取的分配律。

- 用到 `Or.elim` 與 `Or.resolve_left : a ∨ b → ¬ a → b`（從析取中排除一個分支）。
- 這兩條本來直覺主義就可證，但本庫選了 em 版本，所以 `#print axioms` 會顯示依賴 `em`。結論：**公理依賴是證明的性質，不一定是命題的性質**。

**`exists_or_distrib`**：`(∃ x, P x ∨ Q x) ↔ (∃ x, P x) ∨ (∃ x, Q x)`

- 取見證者必須用 `h.elim fun x hx => ...` 或 `Exists.elim`，沒有 `.1` 投影可用。
- 正向與反向的 `h` 是不同變數。

**`not_forall`（需要 em）**：`¬ (∀ x, P x) ↔ ∃ x, ¬ P x`

- 正向：對 `∃ x, ¬ P x` 用排中律。
  - `hex`：直接得證。
  - `hnex`：用 `dne` 對每個 x 證明 `P x`，構成 `∀ x, P x`，與 `h : ¬ ∀ x, P x` 一起餵給 `absurd`。
- 反向：模式匹配 `⟨x, hnp⟩` 與 `hall : ∀ x, P x`，`hnp (hall x)` 得 `False`。
- 為什麼需要 em：直覺主義下，「不是全都成立」不能讓你主動挑出那個反例 x。

###  Peano 公理

```lean
theorem succ_ne_zero (n : Nat) : n + 1 ≠ 0 := Nat.succ_ne_zero n

theorem peano_induction {P : Nat → Prop}
    (h0 : P 0) (hs : ∀ n, P n → P (n + 1)) : ∀ n, P n :=
  Nat.rec h0 hs
```

- Lean 的 `Nat` 是歸納型別，`Nat.rec` 是 kernel 的結構遞迴算子，**不是公理**。
- `P : Nat → Prop` 是命題族，不是單一命題，這正是歸納法能運作的原因。
- `n + 1` 與 `Nat.succ n` 定義相等，所以可以直接配對。

---

## 哪些定理需要排中律

以下是文件中用 `#print axioms` 實測的稽核結果：

| 定理 | 依賴的公理 | 說明 |
| --- | --- | --- |
| `em` | `Minilib.em` | 本層唯一公理 |
| `by_contra`、`dne`、`not_not` | `Minilib.em` | 經典推理鏈 |
| `demorgan_and`、`not_imp`、`not_forall` | `Minilib.em` | 確實需要排中律 |
| `not_false_iff_true` | `Minilib.em` | 用 `by_contra` 當正向 |
| `and_or_distrib_left`、`or_and_distrib_left` | `Minilib.em` | 本庫選用 em 版本（命題本身直覺可證） |
| `imp_refl`、`imp_trans` | 無 | 純函數組合 |
| `and_comm`、`and_assoc`、`or_comm`、`or_assoc` | 無 | 純結構操作 |
| `demorgan_or`、`contraposition` | 無 | 直覺主義即可 |
| `forall_and_distrib`、`exists_or_distrib` | 無 | 純量詞操作 |
| `succ_ne_zero` | `propext` | 來自 Lean core，非本庫引入 |
| `peano_induction` | 無 | `Nat.rec` 是核心遞迴子，不是公理 |

---

## 容易搞混的地方

1. **`by_contra` 的參數 `h : ¬ p → False` 其實就是 `¬¬p`。** 看起來像「從否定到矛盾的函數」，實際上與 `dne` 敘述完全相同。
2. **`hn` 的型別是 `¬ p`，不是 `¬¬p`。** 因為目標 `¬¬p` 被展開成 `(¬p) → False`，lambda 的參數型別沿著展開後的箭頭往下走。
3. **同名變數不是同一個變數。** `and_comm`、`or_assoc`、`not_imp` 等處都有遮蔽現象，要靠位置與型別區分。
4. **`h.left` 能用，`h.elim` 才是 Or / Exists 的拆法。** 搞錯會直接編譯失敗。
5. **顯式 vs. 隱式參數。** `em p`、`imp_refl p` 要寫出 p；`by_contra`、`dne` 的 p 由 Lean 自動推斷。

---

## 這一層如何支撐整個函式庫

```
Logic ──► Set       compl_compl, union_compl
      ──► Algebra   mul_eq_zero
      ──► Calculus  archimedean, 極限
      ──► ProbStat  互斥與可加性
Set, Algebra ──► Calculus ──► Geometry, ProbStat
```

- **Set 層**：`compl_compl`（雙重補集回到原集合）本質上就是 `not_not`，只是把命題換成謂詞 `a ∈ s`。
- **Algebra 層**：`mul_eq_zero`（無零因子）先 `cases em (a = 0)`，若 a ≠ 0 就用 a 可逆把 `a * b = 0` 化為 `b = 0`。
- **Calculus 層**：Archimedean 性質靠 `not_forall` 把「不是所有 y 都 ≤ L-1」拆成「存在 y 使 ¬(y ≤ L-1)」，再用 `not_imp` 取出 `y ∈ S ∧ ¬(y ≤ L-1)`。
- **ProbStat 層**：機率的可加性要求集合互斥，判定過程大量用 `cases em (a ∈ s)`。

---

## 讀 Logic.lean 的四個層次

1. **型別層**：看懂 `¬ p`、`p → q`、`p ∧ q`、`p ∨ q`、`p ↔ q` 各自是什麼結構（`Not` / `→` / `And` / `Or` / `Iff`）。
2. **綁定層**：每個變數是誰綁定的？型別是什麼？資料往哪流？
3. **推理層**：哪些定理用得到 `em`，哪些不需要，以及為什麼。
4. **系統層**：這一層如何被 Set / Algebra / Calculus / ProbStat 消費。

---

## 總結

**Logic.lean 用「排中律」這一條公理，把直覺主義的底座撐成完整的經典邏輯；其餘的定律全是由它推出的定理，而且每個定理依賴哪些公理，都能由電腦檢查出來。**

### Lean 證明的價值

- **零漏洞**：由電腦檢查，不靠人工審稿。
- **可追溯**：用 `#print axioms` 精確知道依賴哪些公理。
- **可累積**：證好的定理能被後面的證明重複使用。

