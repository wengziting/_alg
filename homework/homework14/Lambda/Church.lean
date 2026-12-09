import Lambda.Confluence
/-!
# Church numerals and a verified normal-order evaluator
-/
namespace Lambda
open Tm

/-- Leftmost-outermost (normal order) one-step reduction. -/
def step : Tm → Option Tm
  | var _ => none
  | lam b => (step b).map Tm.lam
  | app (lam b) a => some (b.inst a)
  | app f a =>
    match step f with
    | some f' => some (app f' a)
    | none => (step a).map (Tm.app f)

theorem step_sound : ∀ {t t' : Tm}, step t = some t' → Beta t t' := by
  intro t
  induction t with
  | var n => intro t' h; simp [step] at h
  | lam b ih =>
    intro t' h
    simp only [step] at h
    cases hb : step b with
    | none => rw [hb] at h; simp at h
    | some b' =>
      rw [hb] at h
      simp at h
      subst h
      exact Beta.lam (ih hb)
  | app f a ihf iha =>
    intro t' h
    cases f with
    | lam b =>
      simp only [step] at h
      cases h
      exact Beta.beta _ _
    | var n =>
      simp only [step] at h
      cases ha : step a with
      | none => rw [ha] at h; simp at h
      | some a' => rw [ha] at h; simp at h; subst h; exact Beta.appR _ (iha ha)
    | app g g' =>
      simp only [step] at h
      cases hf : step (app g g') with
      | some f' => rw [hf] at h; simp at h; subst h; exact Beta.appL _ (ihf hf)
      | none =>
        rw [hf] at h
        cases ha : step a with
        | none => rw [ha] at h; simp at h
        | some a' => rw [ha] at h; simp at h; subst h; exact Beta.appR _ (iha ha)

/-- Run at most `n` normal-order steps. -/
def evalN : Nat → Tm → Tm
  | 0, t => t
  | n+1, t =>
    match step t with
    | none => t
    | some t' => evalN n t'

theorem red_evalN : ∀ (n : Nat) (t : Tm), Red t (evalN n t) := by
  intro n
  induction n with
  | zero => intro t; exact .refl _
  | succ n ih =>
    intro t
    simp only [evalN]
    cases h : step t with
    | none => exact .refl _
    | some t' => exact (Star.single (step_sound h)).trans (ih t')

/-! ### Church encodings -/

/-- `λ f x. f^n x` -/
def iter : Nat → Tm
  | 0 => var 0
  | n+1 => app (var 1) (iter n)

def cnum (n : Nat) : Tm := lam (lam (iter n))

/-- `λ m n f x. m f (n f x)` -/
def plus : Tm := lam (lam (lam (lam (app (app (var 3) (var 1)) (app (app (var 2) (var 1)) (var 0))))))
/-- `λ m n f x. m (n f) x` -/
def mul : Tm := lam (lam (lam (lam (app (app (var 3) (app (var 2) (var 1))) (var 0)))))
/-- `λ n f x. f (n f x)` -/
def csucc : Tm := lam (lam (lam (app (var 1) (app (app (var 2) (var 1)) (var 0)))))
/-- `λ m n. n m` (exponentiation) -/
def cpow : Tm := lam (lam (app (var 0) (var 1)))

theorem succ_two : evalN 100 (app csucc (cnum 2)) = cnum 3 := by decide
theorem plus_2_3 : evalN 200 (app (app plus (cnum 2)) (cnum 3)) = cnum 5 := by decide
theorem mul_3_4 : evalN 500 (app (app mul (cnum 3)) (cnum 4)) = cnum 12 := by decide
theorem pow_2_3 : evalN 500 (app (app cpow (cnum 2)) (cnum 3)) = cnum 8 := by decide

/-- `2 + 3 ↠ 5` as a genuine β-reduction sequence. -/
theorem plus_2_3_red : Red (app (app plus (cnum 2)) (cnum 3)) (cnum 5) := by
  have := red_evalN 200 (app (app plus (cnum 2)) (cnum 3))
  rwa [plus_2_3] at this

theorem mul_3_4_red : Red (app (app mul (cnum 3)) (cnum 4)) (cnum 12) := by
  have := red_evalN 500 (app (app mul (cnum 3)) (cnum 4))
  rwa [mul_3_4] at this

/-- Y-combinator. -/
def Ycomb : Tm :=
  lam (app (lam (app (var 1) (app (var 0) (var 0)))) (lam (app (var 1) (app (var 0) (var 0)))))

/-- `λx. f (x x)` (with `f` weakened under the binder). -/
def YA (f : Tm) : Tm := lam (app (f.ren Nat.succ) (app (var 0) (var 0)))

theorem inst_ren_succ (g a : Tm) : (g.ren Nat.succ).sub (single a) = g := by
  rw [sub_ren]
  exact sub_var g

/-- `Y f` and `f (Y f)` have a common reduct, hence are β-convertible. -/
theorem Y_fixpoint (f : Tm) : ∃ d, Red (app Ycomb f) d ∧ Red (app f (app Ycomb f)) d := by
  have h1 : Beta (app Ycomb f) (app (YA f) (YA f)) := Beta.beta _ _
  have h2 : Beta (app (YA f) (YA f)) (app f (app (YA f) (YA f))) := by
    have key : (app (f.ren Nat.succ) (app (var 0) (var 0))).inst (YA f)
        = app f (app (YA f) (YA f)) := by
      show app ((f.ren Nat.succ).sub (single (YA f))) (app (YA f) (YA f)) = _
      rw [inst_ren_succ]
    rw [← key]
    exact Beta.beta _ _
  exact ⟨app f (app (YA f) (YA f)),
    (Star.single h1).trans (Star.single h2),
    Red.appR f (Star.single h1)⟩

end Lambda
