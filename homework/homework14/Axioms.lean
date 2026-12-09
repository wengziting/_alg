/-!
# Hilbert's axioms for plane geometry (Grundlagen der Geometrie), in Lean 4 core

Points `Pt`, lines `Ln`, primitive relations
* `inc p l`          — point `p` lies on line `l`            (Group I)
* `between a b c`    — `b` lies between `a` and `c`          (Group II)
* `cong a b c d`     — segment `ab` ≡ segment `cd`           (Group III)
* `angCong a b c d e f` — angle ∠abc ≅ angle ∠def (vertex in the middle)

Groups: I incidence (plane part I.1–I.3), II order, III congruence, IV parallels
(Playfair form), V continuity (Archimedes; Dedekind/line completeness is not formalised).

Simplifications (documented honestly):
* Only the *plane* axioms are used (I.4–I.8 are the space axioms).
* Hilbert's III.4 (transport of angles) is replaced by its consequence that angle
  congruence is an equivalence relation on genuine angles, plus ∠abc ≅ ∠cba.
  Existence/uniqueness of angle transport is not stated.
-/
namespace Hilbert

/-- Group I: axioms of incidence (plane). -/
class IncidenceGeometry (Pt : Type) (Ln : outParam Type) where
  inc : Pt → Ln → Prop
  /-- I.1  two distinct points lie on a line -/
  I1 : ∀ {a b : Pt}, a ≠ b → ∃ l : Ln, inc a l ∧ inc b l
  /-- I.2  …and on only one line -/
  I2 : ∀ {a b : Pt} {l m : Ln}, a ≠ b → inc a l → inc b l → inc a m → inc b m → l = m
  /-- I.3a every line contains at least two points -/
  I3a : ∀ l : Ln, ∃ a b : Pt, a ≠ b ∧ inc a l ∧ inc b l
  /-- I.3b there exist three points not on one line -/
  I3b : ∃ a b c : Pt, ¬ ∃ l : Ln, inc a l ∧ inc b l ∧ inc c l

export IncidenceGeometry (inc)

def Collinear {Pt Ln : Type} [IncidenceGeometry Pt Ln] (a b c : Pt) : Prop :=
  ∃ l : Ln, inc a l ∧ inc b l ∧ inc c l

/-- Group II: axioms of order. -/
class OrderGeometry (Pt : Type) (Ln : outParam Type) extends IncidenceGeometry Pt Ln where
  between : Pt → Pt → Pt → Prop
  /-- II.1  betweenness is symmetric, and implies collinear + pairwise distinct -/
  II1a : ∀ {a b c : Pt}, between a b c → Collinear a b c ∧ a ≠ b ∧ a ≠ c ∧ b ≠ c
  II1b : ∀ {a b c : Pt}, between a b c → between c b a
  /-- II.2  every segment can be extended: `c` between `a` and `b` -/
  II2 : ∀ {a c : Pt}, a ≠ c → ∃ b : Pt, between a c b
  /-- II.3  of three points on a line at most one lies between the others -/
  II3 : ∀ {a b c : Pt}, between a b c → ¬ between b a c ∧ ¬ between a c b
  /-- II.4  Pasch's axiom -/
  II4 : ∀ {a b c : Pt}, ¬ Collinear a b c → ∀ l : Ln,
    ¬ inc a l → ¬ inc b l → ¬ inc c l →
    (∃ p, inc p l ∧ between a p b) → ∃ q, inc q l ∧ (between a q c ∨ between b q c)

export OrderGeometry (between)

/-- `q` lies on the ray from `o` through `p`. -/
def OnRay {Pt Ln : Type} [OrderGeometry Pt Ln] (o p q : Pt) : Prop :=
  q ≠ o ∧ (q = p ∨ between o p q ∨ between o q p)

/-- Group III: axioms of congruence. -/
class CongruenceGeometry (Pt : Type) (Ln : outParam Type) extends OrderGeometry Pt Ln where
  cong : Pt → Pt → Pt → Pt → Prop
  angCong : Pt → Pt → Pt → Pt → Pt → Pt → Prop
  /-- III.1  every segment is congruent to itself and to its reverse -/
  III1a : ∀ a b : Pt, cong a b a b
  III1b : ∀ a b : Pt, cong a b b a
  /-- III.1' segment transport: a copy of `ab` on any ray -/
  III1c : ∀ {a b o p : Pt}, a ≠ b → o ≠ p → ∃ q, OnRay o p q ∧ cong a b o q
  /-- III.2  two segments congruent to a third are congruent -/
  III2 : ∀ {a b c d e f : Pt}, cong a b c d → cong a b e f → cong c d e f
  /-- III.3  addition of segments -/
  III3 : ∀ {a b c a' b' c' : Pt}, between a b c → between a' b' c' →
    cong a b a' b' → cong b c b' c' → cong a c a' c'
  /-- III.4  angle congruence is an equivalence, and ∠abc ≅ ∠cba -/
  III4a : ∀ {a b c : Pt}, ¬ Collinear a b c → angCong a b c a b c
  III4b : ∀ {a b c : Pt}, ¬ Collinear a b c → angCong a b c c b a
  III4c : ∀ {a b c d e f : Pt}, ¬ Collinear a b c → ¬ Collinear d e f →
    angCong a b c d e f → angCong d e f a b c
  III4d : ∀ {a b c d e f g h i : Pt}, ¬ Collinear a b c → ¬ Collinear d e f → ¬ Collinear g h i →
    angCong a b c d e f → angCong d e f g h i → angCong a b c g h i
  /-- III.5  (SAS) two sides and the included angle determine the next angle -/
  III5 : ∀ {a b c a' b' c' : Pt}, ¬ Collinear a b c → ¬ Collinear a' b' c' →
    cong a b a' b' → cong a c a' c' → angCong b a c b' a' c' → angCong a b c a' b' c'

export CongruenceGeometry (cong angCong)

/-- Group IV: Playfair's form of the parallel axiom. -/
class ParallelAxiom (Pt : Type) (Ln : outParam Type) [IncidenceGeometry Pt Ln] : Prop where
  IV : ∀ (l : Ln) (p : Pt), ¬ inc p l →
    ∃ m : Ln, (inc p m ∧ ¬ ∃ x : Pt, inc x l ∧ inc x m) ∧
      ∀ m' : Ln, (inc p m' ∧ ¬ ∃ x : Pt, inc x l ∧ inc x m') → m' = m

/-- `Marks c d p q n s`: starting with consecutive marked points `p, q`,
after `n` further steps of length `cd` (each going on away from `p`) we reach `s`. -/
inductive Marks {Pt Ln : Type} [CongruenceGeometry Pt Ln] (c d : Pt) : Pt → Pt → Nat → Pt → Prop
  | zero (p q : Pt) : Marks c d p q 0 q
  | step {p q r : Pt} {n : Nat} {s : Pt} :
      between p q r → cong q r c d → Marks c d q r n s → Marks c d p q (n+1) s

/-- Group V.1: the axiom of Archimedes. -/
class ArchimedeanAxiom (Pt : Type) (Ln : outParam Type) [CongruenceGeometry Pt Ln] : Prop where
  V1 : ∀ {a a₁ b c d : Pt}, between a a₁ b → cong a a₁ c d →
    ∃ n s, Marks c d a a₁ n s ∧ between a b s

end Hilbert
