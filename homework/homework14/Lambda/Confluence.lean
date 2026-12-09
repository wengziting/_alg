import Lambda.Basic
/-!
# Church–Rosser theorem (Tait–Martin-Löf / Takahashi proof)

`Par` is parallel reduction; `cd` is the complete development.
Key lemma: `Par t t' → Par t' (cd t)` gives the diamond property for `Par`,
hence confluence of `Star Par = Red`.
-/
namespace Lambda
open Tm

inductive Par : Tm → Tm → Prop where
  | var (n : Nat) : Par (var n) (var n)
  | lam {b b' : Tm} : Par b b' → Par (lam b) (lam b')
  | app {f f' a a' : Tm} : Par f f' → Par a a' → Par (app f a) (app f' a')
  | beta {b b' a a' : Tm} : Par b b' → Par a a' → Par (app (lam b) a) (b'.inst a')

theorem Par.refl : ∀ t : Tm, Par t t
  | Tm.var n => Par.var n
  | Tm.app f a => Par.app (Par.refl f) (Par.refl a)
  | Tm.lam b => Par.lam (Par.refl b)

theorem Par.ren {t t' : Tm} (h : Par t t') : ∀ ξ : Nat → Nat, Par (t.ren ξ) (t'.ren ξ) := by
  induction h with
  | var n => intro ξ; exact Par.var _
  | lam _ ih => intro ξ; exact Par.lam (ih _)
  | app _ _ ihf iha => intro ξ; exact Par.app (ihf _) (iha _)
  | beta _ _ ihb iha =>
    intro ξ
    rw [inst_ren]
    exact Par.beta (ihb _) (iha _)

theorem Par.sub {t t' : Tm} (h : Par t t') :
    ∀ σ τ : Nat → Tm, (∀ n, Par (σ n) (τ n)) → Par (t.sub σ) (t'.sub τ) := by
  induction h with
  | var n => intro σ τ hστ; exact hστ n
  | lam _ ih =>
    intro σ τ hστ
    refine Par.lam (ih _ _ ?_)
    intro n
    cases n with
    | zero => exact Par.var 0
    | succ n => exact (hστ n).ren _
  | app _ _ ihf iha => intro σ τ hστ; exact Par.app (ihf _ _ hστ) (iha _ _ hστ)
  | beta _ _ ihb iha =>
    intro σ τ hστ
    rw [inst_sub]
    refine Par.beta (ihb _ _ ?_) (iha _ _ hστ)
    intro n
    cases n with
    | zero => exact Par.var 0
    | succ n => exact (hστ n).ren _

theorem Par.inst {b b' a a' : Tm} (hb : Par b b') (ha : Par a a') :
    Par (b.inst a) (b'.inst a') := by
  refine hb.sub _ _ ?_
  intro n
  cases n with
  | zero => exact ha
  | succ n => exact Par.var n

theorem Beta.toPar {t t' : Tm} (h : Beta t t') : Par t t' := by
  induction h with
  | beta b a => exact Par.beta (Par.refl b) (Par.refl a)
  | appL a _ ih => exact Par.app ih (Par.refl a)
  | appR f _ ih => exact Par.app (Par.refl f) ih
  | lam _ ih => exact Par.lam ih

theorem Par.toRed {t t' : Tm} (h : Par t t') : Red t t' := by
  induction h with
  | var n => exact .refl _
  | lam _ ih => exact ih.lam
  | app _ _ ihf iha => exact Red.app ihf iha
  | beta _ _ ihb iha =>
    refine (Red.app (Red.lam ihb) iha).trans (Star.single ?_)
    exact Beta.beta _ _

/-- Complete development: contract all redexes present in the term. -/
def cd : Tm → Tm
  | var n => var n
  | lam b => lam (cd b)
  | app (lam b) a => (cd b).inst (cd a)
  | app f a => app (cd f) (cd a)

theorem par_cd {t t' : Tm} (h : Par t t') : Par t' (cd t) := by
  induction h with
  | var n => exact Par.var n
  | lam _ ih => exact Par.lam ih
  | @app f f' a a' hf ha ihf iha =>
    cases f with
    | var n => exact Par.app ihf iha
    | app g g' => exact Par.app ihf iha
    | lam b =>
      cases hf with
      | lam hb =>
        cases ihf with
        | lam hb' => exact Par.beta hb' iha
  | beta _ _ ihb iha => exact Par.inst ihb iha

theorem Par.diamond {t a b : Tm} (h₁ : Par t a) (h₂ : Par t b) :
    ∃ c, Par a c ∧ Par b c :=
  ⟨cd t, par_cd h₁, par_cd h₂⟩

/-! ### Confluence from the diamond property (generic) -/

section generic
variable {α : Type} {R : α → α → Prop}

theorem strip (dia : ∀ {a b c}, R a b → R a c → ∃ d, R b d ∧ R c d)
    {a b c : α} (hab : R a b) (hac : Star R a c) : ∃ d, Star R b d ∧ R c d := by
  induction hac with
  | refl => exact ⟨b, .refl _, hab⟩
  | tail _ hcc' ih =>
    obtain ⟨d, hbd, hc'd⟩ := ih
    obtain ⟨e, hde, hce⟩ := dia hc'd hcc'
    exact ⟨e, .tail hbd hde, hce⟩

theorem star_confluent (dia : ∀ {a b c}, R a b → R a c → ∃ d, R b d ∧ R c d)
    {a b c : α} (hab : Star R a b) (hac : Star R a c) : ∃ d, Star R b d ∧ Star R c d := by
  induction hab with
  | refl => exact ⟨c, hac, .refl _⟩
  | tail _ hbb' ih =>
    obtain ⟨d, hbd, hcd⟩ := ih
    obtain ⟨e, hb'e, hde⟩ := strip dia hbb' hbd
    exact ⟨e, hb'e, .tail hcd hde⟩

end generic

theorem Red.toStarPar {t t' : Tm} (h : Red t t') : Star Par t t' :=
  Star.lift id (fun _ _ h => h.toPar) h

theorem StarPar.toRed {t t' : Tm} (h : Star Par t t') : Red t t' :=
  Star.bind (fun _ _ h => h.toRed) h

/-- **Church–Rosser theorem** for untyped λ-calculus. -/
theorem church_rosser {a b c : Tm} (h₁ : Red a b) (h₂ : Red a c) :
    ∃ d, Red b d ∧ Red c d := by
  obtain ⟨d, hb, hc⟩ :=
    star_confluent (R := Par) (fun h₁ h₂ => Par.diamond h₁ h₂) h₁.toStarPar h₂.toStarPar
  exact ⟨d, StarPar.toRed hb, StarPar.toRed hc⟩

end Lambda
