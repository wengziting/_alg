import Hilbert.Axioms
/-!
# Theorems derived from Hilbert's axioms (plane)

Group I   : collinearity basics, a point off every line, two lines meet in ≤ 1 point.
Group II  : every line has three points; **between-existence** (Hilbert's Theorem 3,
            proved from II.2 + II.3 + Pasch).
Group III : segment congruence is an equivalence relation; **base angles of an isosceles
            triangle are congruent** (Pons Asinorum, via SAS).
Group IV  : transitivity of parallelism from Playfair.
-/
namespace Hilbert
open IncidenceGeometry OrderGeometry CongruenceGeometry

/-! ## Group I -/
section Incidence
variable {Pt Ln : Type} [IncidenceGeometry Pt Ln]

theorem Collinear.swap12 {a b c : Pt} : Collinear (Ln := Ln) a b c → Collinear (Ln := Ln) b a c :=
  fun ⟨l, ha, hb, hc⟩ => ⟨l, hb, ha, hc⟩

theorem Collinear.swap23 {a b c : Pt} : Collinear (Ln := Ln) a b c → Collinear (Ln := Ln) a c b :=
  fun ⟨l, ha, hb, hc⟩ => ⟨l, ha, hc, hb⟩

theorem inc_of_collinear {a b c : Pt} {l : Ln} (hab : a ≠ b) (ha : inc a l) (hb : inc b l)
    (h : Collinear (Ln := Ln) a b c) : inc c l := by
  obtain ⟨m, ham, hbm, hcm⟩ := h
  have : m = l := I2 hab ham hbm ha hb
  rw [← this]; exact hcm

/-- Two distinct lines have at most one point in common. -/
theorem lines_meet_at_most_once {l m : Ln} {a b : Pt} (hlm : l ≠ m)
    (hal : inc a l) (ham : inc a m) (hbl : inc b l) (hbm : inc b m) : a = b := by
  refine Classical.byContradiction fun h => ?_
  exact hlm (I2 h hal hbl ham hbm)

/-- Every line has a point not on it. -/
theorem exists_point_off_line (l : Ln) : ∃ p : Pt, ¬ inc p l := by
  obtain ⟨a, b, c, h⟩ := (I3b : ∃ a b c : Pt, ¬ ∃ l : Ln, inc a l ∧ inc b l ∧ inc c l)
  by_cases ha : inc a l
  · by_cases hb : inc b l
    · by_cases hc : inc c l
      · exact absurd ⟨l, ha, hb, hc⟩ h
      · exact ⟨c, hc⟩
    · exact ⟨b, hb⟩
  · exact ⟨a, ha⟩

end Incidence

/-! ## Group II -/
section Order
variable {Pt Ln : Type} [OrderGeometry Pt Ln]

theorem between_symm {a b c : Pt} : between (Ln := Ln) a b c ↔ between (Ln := Ln) c b a :=
  ⟨II1b, II1b⟩

/-- Every line contains three distinct points, one between the other two. -/
theorem exists_three_on_line (l : Ln) :
    ∃ a b c : Pt, inc a l ∧ inc b l ∧ inc c l ∧ between (Ln := Ln) a b c := by
  obtain ⟨a, c, hac, hal, hcl⟩ := I3a (Pt := Pt) l
  obtain ⟨b, hb⟩ := II2 hac
  have hbl : inc b l := inc_of_collinear hac hal hcl (II1a hb).1
  exact ⟨a, c, b, hal, hcl, hbl, hb⟩

/-- **Hilbert's Theorem 3**: between any two distinct points there is a third. -/
theorem exists_between {a c : Pt} (hac : a ≠ c) : ∃ b : Pt, between (Ln := Ln) a b c := by
  obtain ⟨l, hal, hcl⟩ := I1 (Ln := Ln) hac
  obtain ⟨e, hel⟩ := exists_point_off_line (Pt := Pt) l
  have hae : a ≠ e := by rintro rfl; exact hel hal
  obtain ⟨f, haef⟩ := II2 (Ln := Ln) hae
  obtain ⟨⟨m, ham, hem, hfm⟩, -, haf, hef⟩ := II1a haef
  have hfl : ¬ inc f l := by
    intro hf
    have : l = m := I2 haf hal hf ham hfm
    exact hel (by rw [this]; exact hem)
  have hfc : f ≠ c := by rintro rfl; exact hfl hcl
  obtain ⟨g, hfcg⟩ := II2 (Ln := Ln) hfc
  obtain ⟨⟨n, hfn, hcn, hgn⟩, -, hfg, hcg⟩ := II1a hfcg
  have hcm : ¬ inc c m := by
    intro hc
    have : l = m := I2 hac hal hcl ham hc
    exact hel (by rw [this]; exact hem)
  have hnc : ¬ Collinear (Ln := Ln) a f c := by
    rintro ⟨p, hap, hfp, hcp⟩
    have : p = l := I2 hac hap hcp hal hcl
    exact hfl (by rw [← this]; exact hfp)
  have heg : e ≠ g := by
    intro h
    rw [← h] at hgn
    have : n = m := I2 hef.symm hfn hgn hfm hem
    exact hcm (by rw [← this]; exact hcn)
  obtain ⟨k, hek, hgk⟩ := I1 (Ln := Ln) heg
  have haK : ¬ inc a k := by
    intro h
    have hkm : k = m := I2 hae h hek ham hem
    have hgm : inc g m := by rw [← hkm]; exact hgk
    have : n = m := I2 hfg hfn hgn hfm hgm
    exact hcm (by rw [← this]; exact hcn)
  have hfK : ¬ inc f k := by
    intro h
    have hkm : k = m := I2 hef hek h hem hfm
    exact haK (by rw [hkm]; exact ham)
  have hcK : ¬ inc c k := by
    intro h
    have hkn : k = n := I2 hcg h hgk hcn hgn
    exact hfK (by rw [hkn]; exact hfn)
  obtain ⟨q, hqk, hq⟩ := II4 hnc k haK hfK hcK ⟨e, hek, haef⟩
  rcases hq with h | h
  · exact ⟨q, h⟩
  · exfalso
    obtain ⟨⟨r, hfr, hqr, hcr⟩, -⟩ := II1a h
    have hrn : r = n := I2 hfc hfr hcr hfn hcn
    have hqn : inc q n := by rw [← hrn]; exact hqr
    by_cases hqg : q = g
    · subst hqg
      exact (II3 h).2 hfcg
    · have hkn : k = n := I2 hqg hqk hgk hqn hgn
      exact hfK (by rw [hkn]; exact hfn)

end Order

/-! ## Group III -/
section Congruence
variable {Pt Ln : Type} [CongruenceGeometry Pt Ln]

theorem cong_refl (a b : Pt) : cong (Ln := Ln) a b a b := III1a a b

theorem cong_symm {a b c d : Pt} (h : cong (Ln := Ln) a b c d) : cong (Ln := Ln) c d a b :=
  III2 h (III1a a b)

theorem cong_trans {a b c d e f : Pt} (h₁ : cong (Ln := Ln) a b c d) (h₂ : cong (Ln := Ln) c d e f) :
    cong (Ln := Ln) a b e f :=
  III2 (cong_symm h₁) h₂

theorem cong_flip_left {a b c d : Pt} (h : cong (Ln := Ln) a b c d) : cong (Ln := Ln) b a c d :=
  cong_trans (cong_symm (III1b a b)) h

/-- **Pons asinorum**: base angles of an isosceles triangle are congruent. -/
theorem isosceles_base_angles {a b c : Pt} (hnc : ¬ Collinear (Ln := Ln) a b c)
    (h : cong (Ln := Ln) a b a c) : angCong (Ln := Ln) a b c a c b := by
  have hnc' : ¬ Collinear (Ln := Ln) a c b := fun hh => hnc hh.swap23
  have hnc'' : ¬ Collinear (Ln := Ln) b a c := fun hh => hnc hh.swap12
  exact III5 hnc hnc' h (cong_symm h) (III4b hnc'')

end Congruence

/-! ## Group IV -/
section Parallel
variable {Pt Ln : Type} [IncidenceGeometry Pt Ln] [ParallelAxiom Pt Ln]

/-- Transitivity of parallelism (from Playfair's axiom): if `l ∥ m` and `m ∥ n`
then `l = n` or `l ∥ n`. -/
theorem parallel_trans {l m n : Ln}
    (h₁ : ¬ ∃ x : Pt, inc x l ∧ inc x m) (h₂ : ¬ ∃ x : Pt, inc x m ∧ inc x n) :
    l = n ∨ ¬ ∃ x : Pt, inc x l ∧ inc x n := by
  by_cases hex : ∃ x : Pt, inc x l ∧ inc x n
  · left
    obtain ⟨p, hpl, hpn⟩ := hex
    have hpm : ¬ inc p m := fun h => h₁ ⟨p, hpl, h⟩
    obtain ⟨u, -, huniq⟩ := ParallelAxiom.IV m p hpm
    have hl : l = u := huniq l ⟨hpl, fun ⟨x, hxm, hxl⟩ => h₁ ⟨x, hxl, hxm⟩⟩
    have hn : n = u := huniq n ⟨hpn, h₂⟩
    rw [hl, hn]
  · right; exact hex

end Parallel
end Hilbert
