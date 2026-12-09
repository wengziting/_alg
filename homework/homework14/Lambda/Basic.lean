/-!
# Untyped λ-calculus with de Bruijn indices (no Mathlib)

* `Tm`    : terms (`var n`, `app f a`, `lam b`)
* `ren`   : renaming, `sub` : parallel substitution (Autosubst style)
* `inst b a` : β-contractum `b[a/0]`
* `Beta`  : one-step β-reduction, `Star` : reflexive–transitive closure
-/
namespace Lambda

inductive Tm where
  | var : Nat → Tm
  | app : Tm → Tm → Tm
  | lam : Tm → Tm
  deriving DecidableEq, Repr

open Tm

/-- Extend a renaming under a binder. -/
def ext (ξ : Nat → Nat) : Nat → Nat
  | 0 => 0
  | n+1 => ξ n + 1

def Tm.ren (ξ : Nat → Nat) : Tm → Tm
  | var n => var (ξ n)
  | app f a => app (f.ren ξ) (a.ren ξ)
  | lam b => lam (b.ren (ext ξ))

/-- Extend a substitution under a binder. -/
def up (σ : Nat → Tm) : Nat → Tm
  | 0 => var 0
  | n+1 => (σ n).ren Nat.succ

def Tm.sub (σ : Nat → Tm) : Tm → Tm
  | var n => σ n
  | app f a => app (f.sub σ) (a.sub σ)
  | lam b => lam (b.sub (up σ))

def single (a : Tm) : Nat → Tm
  | 0 => a
  | n+1 => var n

/-- `b.inst a = b[a/0]` (the β-contractum of `(λ. b) a`). -/
def Tm.inst (b a : Tm) : Tm := b.sub (single a)

/-! ### Substitution lemmas -/

theorem ext_ext (ξ ζ : Nat → Nat) : (fun n => ext ξ (ext ζ n)) = ext (fun n => ξ (ζ n)) := by
  funext n; cases n <;> rfl

theorem ren_ren (t : Tm) : ∀ ξ ζ : Nat → Nat,
    (t.ren ζ).ren ξ = t.ren (fun n => ξ (ζ n)) := by
  induction t with
  | var n => intro ξ ζ; rfl
  | app f a ihf iha => intro ξ ζ; simp only [Tm.ren, ihf, iha]
  | lam b ih => intro ξ ζ; simp only [Tm.ren, ih, ext_ext]

theorem up_ren (σ : Nat → Tm) (ξ : Nat → Nat) :
    (fun n => (up σ n).ren (ext ξ)) = up (fun n => (σ n).ren ξ) := by
  funext n
  cases n with
  | zero => rfl
  | succ n =>
    simp only [up]
    rw [ren_ren, ren_ren]; rfl

theorem ren_sub (t : Tm) : ∀ (σ : Nat → Tm) (ξ : Nat → Nat),
    (t.sub σ).ren ξ = t.sub (fun n => (σ n).ren ξ) := by
  induction t with
  | var n => intro σ ξ; rfl
  | app f a ihf iha => intro σ ξ; simp only [Tm.sub, Tm.ren, ihf, iha]
  | lam b ih => intro σ ξ; simp only [Tm.sub, Tm.ren, ih, up_ren]

theorem up_sub_ren (σ : Nat → Tm) (ξ : Nat → Nat) :
    (fun n => up σ (ext ξ n)) = up (fun n => σ (ξ n)) := by
  funext n; cases n <;> rfl

theorem sub_ren (t : Tm) : ∀ (σ : Nat → Tm) (ξ : Nat → Nat),
    (t.ren ξ).sub σ = t.sub (fun n => σ (ξ n)) := by
  induction t with
  | var n => intro σ ξ; rfl
  | app f a ihf iha => intro σ ξ; simp only [Tm.sub, Tm.ren, ihf, iha]
  | lam b ih => intro σ ξ; simp only [Tm.sub, Tm.ren, ih, up_sub_ren]

theorem up_sub (σ τ : Nat → Tm) :
    (fun n => (up σ n).sub (up τ)) = up (fun n => (σ n).sub τ) := by
  funext n
  cases n with
  | zero => rfl
  | succ n =>
    simp only [up]
    rw [sub_ren, ren_sub]; rfl

theorem sub_sub (t : Tm) : ∀ (σ τ : Nat → Tm),
    (t.sub σ).sub τ = t.sub (fun n => (σ n).sub τ) := by
  induction t with
  | var n => intro σ τ; rfl
  | app f a ihf iha => intro σ τ; simp only [Tm.sub, ihf, iha]
  | lam b ih => intro σ τ; simp only [Tm.sub, ih, up_sub]

theorem up_var : up var = var := by
  funext n; cases n <;> rfl

theorem sub_var (t : Tm) : t.sub var = t := by
  induction t with
  | var n => rfl
  | app f a ihf iha => simp only [Tm.sub, ihf, iha]
  | lam b ih => simp only [Tm.sub, up_var, ih]

/-- Substitution commutes with β-contraction. -/
theorem inst_sub (b a : Tm) (τ : Nat → Tm) :
    (b.inst a).sub τ = (b.sub (up τ)).inst (a.sub τ) := by
  unfold Tm.inst
  rw [sub_sub, sub_sub]
  congr 1
  funext n
  cases n with
  | zero => rfl
  | succ n =>
    show τ n = ((τ n).ren Nat.succ).sub (single (a.sub τ))
    rw [sub_ren]
    show τ n = (τ n).sub (fun m => var m)
    exact (sub_var _).symm

/-- Renaming commutes with β-contraction. -/
theorem inst_ren (b a : Tm) (ξ : Nat → Nat) :
    (b.inst a).ren ξ = (b.ren (ext ξ)).inst (a.ren ξ) := by
  unfold Tm.inst
  rw [ren_sub, sub_ren]
  congr 1
  funext n
  cases n <;> rfl

/-! ### Reduction -/

inductive Beta : Tm → Tm → Prop where
  | beta (b a : Tm) : Beta (app (lam b) a) (b.inst a)
  | appL {f f' : Tm} (a : Tm) : Beta f f' → Beta (app f a) (app f' a)
  | appR (f : Tm) {a a' : Tm} : Beta a a' → Beta (app f a) (app f a')
  | lam {b b' : Tm} : Beta b b' → Beta (lam b) (lam b')

/-- Reflexive–transitive closure. -/
inductive Star {α : Type} (R : α → α → Prop) : α → α → Prop where
  | refl (a : α) : Star R a a
  | tail {a b c : α} : Star R a b → R b c → Star R a c

namespace Star
variable {α : Type} {R S : α → α → Prop}

theorem single {a b : α} (h : R a b) : Star R a b := .tail (.refl a) h

theorem trans {a b c : α} (h₁ : Star R a b) (h₂ : Star R b c) : Star R a c := by
  induction h₂ with
  | refl => exact h₁
  | tail _ h ih => exact .tail ih h

theorem lift {β : Type} {S : β → β → Prop} (f : α → β)
    (hf : ∀ a b, R a b → S (f a) (f b)) {a b : α} (h : Star R a b) :
    Star S (f a) (f b) := by
  induction h with
  | refl => exact .refl _
  | tail _ h ih => exact .tail ih (hf _ _ h)

theorem bind {a b : α} (hf : ∀ a b, R a b → Star S a b) (h : Star R a b) : Star S a b := by
  induction h with
  | refl => exact .refl _
  | tail _ h ih => exact ih.trans (hf _ _ h)

end Star

/-- Many-step β-reduction. -/
abbrev Red : Tm → Tm → Prop := Star Beta

theorem Red.lam {b b' : Tm} (h : Red b b') : Red (Tm.lam b) (Tm.lam b') :=
  Star.lift Tm.lam (fun _ _ => Beta.lam) h

theorem Red.appL {f f' : Tm} (a : Tm) (h : Red f f') : Red (app f a) (app f' a) :=
  Star.lift (fun f => app f a) (fun _ _ h => Beta.appL a h) h

theorem Red.appR (f : Tm) {a a' : Tm} (h : Red a a') : Red (app f a) (app f a') :=
  Star.lift (fun a => app f a) (fun _ _ h => Beta.appR f h) h

theorem Red.app {f f' a a' : Tm} (hf : Red f f') (ha : Red a a') :
    Red (app f a) (app f' a') :=
  (Red.appL a hf).trans (Red.appR f' ha)

end Lambda
