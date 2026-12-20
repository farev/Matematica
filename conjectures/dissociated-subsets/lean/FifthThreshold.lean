import Mathlib.Algebra.GCDMonoid.Finset
import Mathlib.Algebra.GCDMonoid.Nat
import Mathlib.Algebra.Order.Archimedean.Real.Basic
import Mathlib.Algebra.Order.Floor.Ring
import Mathlib.Algebra.Ring.Int.Parity
import Mathlib.Combinatorics.Additive.Dissociation
import Mathlib.Data.Finset.Card
import Mathlib.Data.Finset.Max
import Mathlib.Data.Finset.Powerset
import Mathlib.Data.Finset.Prod
import Mathlib.Data.Finset.Sort
import Mathlib.Data.Fintype.BigOperators
import Mathlib.Data.Fintype.Pigeonhole
import Mathlib.Data.Int.ModEq
import Mathlib.RingTheory.Coprime.Lemmas
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.Ring

/-!
# The fifth threshold in Erdős problem 963

Tanmay Patil (Macedon), with OpenAI Codex, December 2026.
Credit: @TanmayPatil-1. AI use and references are documented in README.md.

OddDegree.fifth_threshold states both bounds for finite sets of positive
real numbers. We use an integer model, a descending greedy selection
and the odd/even split. The fixed linear cases are proved with omega.
The witness checks use kernel reduction.

Fabian Arevalo posed the exact threshold question in Dissociated subsets of
small sets. The 13-element obstruction is credited there to BAKKAOUI.
NoelSilva's earlier Note A proposes the upper bound. The argument here
uses a different finite case split. No priority claim is made.
-/

open Finset
namespace OddCase963

variable {O A D : Finset ℤ} {k : ℕ} {d : ℤ}

private theorem mulInj (hd : d ≠ 0) : Function.Injective (fun z : ℤ => d * z) :=
  fun _ _ h => mul_left_cancel₀ hd h

private theorem scaled_sum (hd : d ≠ 0) (P : Finset ℤ) :
    (P.image (fun z => d * z)).sum id = d * P.sum id := by
  rw [sum_image (mulInj hd).injOn, mul_sum]
  rfl

theorem scaled_dissociated (hd : d ≠ 0) (dis : AddDissociated (D : Set ℤ)) :
    AddDissociated (↑(D.image (fun z => d * z)) : Set ℤ) := by
  intro U hU V hV eq
  obtain ⟨P, hp, rfl⟩ := subset_image_iff.mp
    (show U ⊆ D.image (fun z => d * z) from hU)
  obtain ⟨N, hn, rfl⟩ := subset_image_iff.mp
    (show V ⊆ D.image (fun z => d * z) from hV)
  change (P.image (fun z => d * z)).sum id = (N.image (fun z => d * z)).sum id at eq
  rw [scaled_sum hd, scaled_sum hd] at eq
  have pe : P = N := dis (show (P : Set ℤ) ⊆ D from hp) (show (N : Set ℤ) ⊆ D from hn)
    (mul_left_cancel₀ hd eq)
  rw [pe]
end OddCase963
namespace Small963
variable {C D P N U V : Finset ℤ} {a b m x y : ℤ} {k : ℕ}
theorem residue_sum (c : ∀ z ∈ C, m ∣ z - a) (p : P ⊆ C) :
    m ∣ P.sum id - (P.card : ℤ) * a := by
  have h := dvd_sum (s := P) (fun z hz => c z (p hz))
  rw [sum_sub_distrib, sum_const, nsmul_eq_mul] at h
  exact h

theorem residue_diff (c : ∀ z ∈ C, m ∣ z - a) (p : P ⊆ C) (n : N ⊆ C) :
    m ∣ P.sum id - N.sum id - ((P.card : ℤ) - N.card) * a := by
  have h := dvd_sub (residue_sum c p) (residue_sum c n)
  rw [show P.sum id - N.sum id - ((P.card : ℤ) - N.card) * a =
    P.sum id - (P.card : ℤ) * a - (N.sum id - (N.card : ℤ) * a) by ring]
  exact h


theorem hit (dis : AddDissociated (D : Set ℤ))
    (fail : ¬ AddDissociated (↑(insert y D) : Set ℤ)) :
    ∃ P N : Finset ℤ, P ⊆ D ∧ N ⊆ D ∧ Disjoint P N ∧ P.sum id - N.sum id = y := by
  obtain ⟨U, V, uu, vv, dj, ne, eq⟩ := not_addDissociated_iff_exists_disjoint.mp fail
  have u : U ⊆ insert y D := uu
  have v : V ⊆ insert y D := vv
  have del (T : Finset ℤ) (s : T ⊆ insert y D) : T.erase y ⊆ D := by
    intro z hz
    exact (mem_insert.mp (s (mem_of_mem_erase hz))).resolve_left (ne_of_mem_erase hz)
  have keep (T : Finset ℤ) (s : T ⊆ insert y D) (n : y ∉ T) : T ⊆ D := by
    simpa [erase_eq_of_notMem n] using del T s
  by_cases hu : y ∈ U
  · refine ⟨V, U.erase y, keep V v (disjoint_left.mp dj hu), del U u,
      dj.symm.mono_right (erase_subset _ _), ?_⟩
    change (∑ z ∈ V, z) - (∑ z ∈ U.erase y, z) = y
    rw [sum_erase_eq_sub hu, ← eq]
    ring
  by_cases hv : y ∈ V
  · refine ⟨U, V.erase y, keep U u hu, del V v, dj.mono_right (erase_subset _ _), ?_⟩
    change (∑ z ∈ U, z) - (∑ z ∈ V.erase y, z) = y
    rw [sum_erase_eq_sub hv, eq]
    ring
  exact (ne (dis (show (U : Set ℤ) ⊆ D from keep U u hu)
    (show (V : Set ℤ) ⊆ D from keep V v hv) eq)).elim
def AtMost (C : Finset ℤ) (k : ℕ) : Prop :=
  ∀ D ⊆ C, D.card = k + 1 → ¬ AddDissociated (D : Set ℤ)
variable {A : Finset ℤ}

theorem remove_common_factor (ne : A.Nonempty) (pos : ∀ x ∈ A, 0 < x)
    (dim : AtMost A k) :
    ∃ B : Finset ℤ, B.card = A.card ∧ (∀ x ∈ B, 0 < x) ∧ AtMost B k ∧ ∃ x ∈ B, Odd x := by
  let d := |A.gcd id|
  have div (x : ℤ) (hx : x ∈ A) : d ∣ x := by
    unfold d
    rw [abs_dvd]
    exact gcd_dvd hx
  have dp : 0 < d := by
    obtain ⟨x, hx⟩ := ne
    have n : d ≠ 0 := by
      intro eq
      have e := div x hx
      rw [eq, zero_dvd_iff] at e
      exact (pos x hx).ne' e
    exact lt_of_le_of_ne (abs_nonneg _) (Ne.symm n)
  let B := A.image (fun z => z / d)
  let f := fun z => d * z
  have inj : Function.Injective f := fun _ _ h => mul_left_cancel₀ dp.ne' h
  have img : B.image f = A := by
    unfold B
    rw [image_image]
    exact (image_congr fun i hi => Int.mul_ediv_cancel' (div i hi)).trans image_id
  refine ⟨B, (card_image_of_injective B inj).symm.trans (congrArg Finset.card img), ?_, ?_, ?_⟩
  · intro x hx
    have p := pos (d * x) (img ▸ mem_image_of_mem f hx)
    exact lt_of_not_ge fun hn => p.not_ge (mul_nonpos_of_nonneg_of_nonpos dp.le hn)
  · intro D ds eq dis
    exact dim (D.image f) ((image_subset_image ds).trans img.subset)
      ((card_image_of_injective D inj).trans eq) (OddCase963.scaled_dissociated dp.ne' dis)
  · by_contra! no
    have all : d * 2 ∣ A.gcd id := by
      apply Finset.dvd_gcd
      intro x hx
      have h : x / d ∈ B := mem_image_of_mem _ hx
      have ev : (2 : ℤ) ∣ x / d := even_iff_two_dvd.mp (Int.not_odd_iff_even.mp (no _ h))
      have e := mul_dvd_mul_left d ev
      rw [Int.mul_ediv_cancel' (div _ hx)] at e
      exact e
    have t : d * 2 ∣ d := by
      exact (dvd_abs _ _).mpr all
    have f : (2 : ℤ) ∣ 1 := (mul_dvd_mul_iff_left dp.ne').mp (by simpa using t)
    norm_num at f

theorem even_part {B : Finset ℤ} (dim : AtMost B (k+1)) {x : ℤ} (hx : x ∈ B)
    (odd : Odd x) : AtMost (B.filter (fun y => ¬ Odd y)) k := by
  intro D sub eq dis
  have even (y : ℤ) (hy : y ∈ D) : 2 ∣ y - (0 : ℤ) := by
    rw [sub_zero, ← even_iff_two_dvd]
    exact Int.not_odd_iff_even.mp (mem_filter.mp (sub hy)).2
  have xd : x ∉ D := fun h => (mem_filter.mp (sub h)).2 odd
  have fail := dim (insert x D)
    (insert_subset_iff.mpr ⟨hx, sub.trans (filter_subset _ _)⟩)
    (by rw [card_insert_of_notMem xd, eq])
  obtain ⟨P, N, p, n, _, e⟩ := hit dis fail
  have r := residue_diff even p n
  rw [e, mul_zero, sub_zero, ← even_iff_two_dvd] at r
  exact Int.not_even_iff_odd.mpr odd r

end Small963
/- A self-contained passage from finite sets of reals to positive integers.
Round two simultaneous dilations in the same thirds of all fractional parts,
including the fractional parts of subset sums. -/

open Finset
namespace Small963

noncomputable def third (x : ℝ) : Fin 3 :=
  ⟨⌊3 * (x - ⌊x⌋)⌋.toNat, by
    have h : ⌊3 * (x - ⌊x⌋)⌋ < 3 := Int.floor_lt.mpr (by
      norm_num
      exact Int.fract_lt_one x)
    omega⟩

private theorem third_bounds (x : ℝ) :
    (third x).val ≤ 3 * (x - ⌊x⌋) ∧ 3 * (x - ⌊x⌋) < (third x).val + 1 := by
  let v : ℝ := 3 * (x - ⌊x⌋)
  have n : 0 ≤ ⌊v⌋ := Int.floor_nonneg.mpr (by unfold v; linarith [Int.floor_le x])
  have e : ((third x).val : ℝ) = (⌊v⌋ : ℝ) := by
    exact_mod_cast Int.toNat_of_nonneg n
  rw [e]
  exact ⟨Int.floor_le v, Int.lt_floor_add_one v⟩

/-- Choose a scale large enough to separate all distinct points of S. -/
private theorem gap (S : Finset ℝ) :
    ∃ M : ℝ, 0 < M ∧ ∀ x ∈ S, ∀ y ∈ S, x < y → 1 ≤ M * (y - x) := by
  classical
  let T := (S ×ˢ S).image (fun p : ℝ × ℝ => 1 / (p.2 - p.1))
  let b := (insert 1 T).max' (insert_nonempty _ _)
  have hb : ∀ {x}, x ∈ T → x ≤ b := fun {x} hx => le_max' _ _ (mem_insert_of_mem hx)
  refine ⟨max 1 b, lt_of_lt_of_le zero_lt_one (le_max_left _ _), ?_⟩
  intro x hx y hy h
  apply (div_le_iff₀ (sub_pos.mpr h)).mp
  exact le_trans (hb (show 1 / (y - x) ∈ T from
    mem_image.mpr ⟨(x, y), mem_product.mpr ⟨hx, hy⟩, rfl⟩)) (le_max_right _ _)

theorem local_integer_map (S : Finset ℝ) :
    ∃ f : ℝ → ℤ, (∀ x ∈ S, ∀ y ∈ S, x < y → f x < f y) ∧
      ∀ x ∈ S, ∀ y ∈ S, x + y ∈ S → f (x + y) = f x + f y := by
  classical
  obtain ⟨M, mp, g⟩ := gap S
  let n := 3 ^ S.card
  let code : Fin (n + 1) → (↥S → Fin 3) := fun i x => third (i.val * M * x.val)
  obtain ⟨u, v, ne, eq⟩ := Fintype.exists_ne_map_eq_of_card_lt code (by simp [n])
  have ord : ∃ i j : Fin (n+1), j < i ∧ code i = code j := by
    rcases lt_or_gt_of_ne ne with l | l
    · exact ⟨v, u, l, eq.symm⟩
    · exact ⟨u, v, l, eq⟩
  obtain ⟨i, j, ji, same⟩ := ord
  let t := i.val * M - j.val * M
  let f := fun x : ℝ => ⌊i.val * M * x⌋ - ⌊j.val * M * x⌋
  have e (x : ℝ) (hx : x ∈ S) : -1 < 3 * (t * x - f x) ∧ 3 * (t * x - f x) < 1 := by
    have h : third (i.val * M * x) = third (j.val * M * x) := congrFun same ⟨x, hx⟩
    have hi := third_bounds (i.val * M * x)
    have hj := third_bounds (j.val * M * x)
    rw [h] at hi
    unfold f t
    rw [Int.cast_sub]
    constructor <;> linarith
  refine ⟨f, ?_, ?_⟩
  · intro x hx y hy h
    have val : (j.val : ℝ) + 1 ≤ i.val := by exact_mod_cast (show j.val + 1 ≤ i.val from ji)
    have mb : M ≤ t := by
      unfold t
      linarith [mul_le_mul_of_nonneg_right val mp.le]
    have lb := (g x hx y hy h).trans (mul_le_mul_of_nonneg_right mb (sub_pos.mpr h).le)
    have le : (f x : ℝ) < f y := by linarith [(e x hx).1, (e y hy).2]
    exact_mod_cast le
  · intro x hx y hy hxy
    have xi := e x hx
    have yi := e y hy
    have si := e _ hxy
    have a : (f (x+y) : ℝ) < f x + f y + 1 := by linarith
    have b : (f x : ℝ) + f y < f (x+y) + 1 := by linarith
    have aa : f (x+y) < f x + f y + 1 := by exact_mod_cast a
    have bb : f x + f y < f (x+y) + 1 := by exact_mod_cast b
    omega

end Small963
/- The order-preserving local integer map transports subset-sum questions. -/

open Finset
namespace Small963

variable {A : Finset ℝ}

/-- The integer model has the same size and preserves all equalities of
subset sums. Dissociated subsets in the image therefore lift to the source. -/
theorem integer_model (pos : ∀ a ∈ A, 0 < a) :
    ∃ B : Finset ℤ, B.card = A.card ∧ (∀ b ∈ B, 0 < b) ∧
      ∀ E ⊆ B, AddDissociated (E : Set ℤ) →
        ∃ D ⊆ A, D.card = E.card ∧ AddDissociated (D : Set ℝ) := by
  classical
  let S := A.powerset.image (fun D => ∑ x ∈ D, x)
  have sm (D : Finset ℝ) (d : D ⊆ A) : ∑ x ∈ D, x ∈ S := by
    exact mem_image.mpr ⟨D, mem_powerset.mpr d, rfl⟩
  have zero : (0 : ℝ) ∈ S := by simpa using sm ∅ (empty_subset _)
  have sub : A ⊆ S := fun x hx => by simpa using sm {x} (singleton_subset_iff.mpr hx)
  obtain ⟨f, lt, add⟩ := local_integer_map S
  have z : f 0 = 0 := by
    have := add 0 zero 0 zero (by simpa using zero)
    rw [add_zero] at this
    omega
  have mono : StrictMonoOn f (A : Set ℝ) :=
    fun _ hx _ hy h => lt _ (sub hx) _ (sub hy) h
  have trans (D : Finset ℝ) (d : D ⊆ A) :
      (∑ y ∈ D.image f, y) = f (∑ x ∈ D, x) := by
    rw [sum_image (mono.injOn.mono (show (D : Set ℝ) ⊆ A from d))]
    induction D using Finset.induction_on with
    | empty => simp [z]
    | @insert x D h ih =>
      obtain ⟨mem, ds⟩ := insert_subset_iff.mp d
      have sx := sm _ d
      rw [sum_insert h] at sx
      rw [sum_insert h, sum_insert h, ih ds, add x (sub mem) _ (sm D ds) sx]
  refine ⟨A.image f, card_image_of_injOn mono.injOn, ?_, ?_⟩
  · intro b hb
    obtain ⟨a, ha, rfl⟩ := mem_image.mp hb
    exact z ▸ lt 0 zero a (sub ha) (pos a ha)
  · intro E he dis
    obtain ⟨D, d, rfl⟩ := subset_image_iff.mp he
    have inj := mono.injOn.mono (show (D : Set ℝ) ⊆ A from d)
    refine ⟨D, d, (card_image_of_injOn inj).symm, ?_⟩
    intro P hp N hn eq
    have p : P ⊆ D := hp
    have n : N ⊆ D := hn
    have ep : P.image f = N.image f := by
      refine dis (show (↑(P.image f) : Set ℤ) ⊆ ↑(D.image f) from image_subset_image p)
        (show (↑(N.image f) : Set ℤ) ⊆ ↑(D.image f) from image_subset_image n) ?_
      change (∑ z ∈ P.image f, z) = ∑ z ∈ N.image f, z
      rw [trans P (p.trans d), trans N (n.trans d)]
      exact congrArg f eq
    exact Subset.antisymm ((image_subset_image_iff_of_injOn inj p n).mp ep.subset)
      ((image_subset_image_iff_of_injOn inj n p).mp ep.symm.subset)

end Small963

open Finset Function
open scoped Classical
noncomputable section
namespace OddDegree

open Small963

/-- A ternary word may use an entry only when the predicate holds. -/
def Reach (p : ℤ → Prop) : List ℤ → ℤ → Prop
  | [], t => t = 0
  | a :: l, t => Reach p l t ∨ p a ∧ (Reach p l (t-a) ∨ Reach p l (t+a))

theorem reach {p : ℤ → Prop} (l : List ℤ) (P N : Finset ℤ)
    (u : ∀ z ∈ P, z ∈ l ∧ p z) (v : ∀ z ∈ N, z ∈ l ∧ p z)
    (dj : Disjoint P N) : Reach p l (P.sum id - N.sum id) := by
  induction l generalizing P N with
  | nil =>
    have a : P = ∅ := eq_empty_iff_forall_notMem.mpr fun x hx => by simpa using (u x hx).1
    have b : N = ∅ := eq_empty_iff_forall_notMem.mpr fun x hx => by simpa using (v x hx).1
    simp [Reach, a, b]
  | cons a l ih =>
    have strip (T : Finset ℤ) (h : ∀ z ∈ T, z ∈ a :: l ∧ p z) :
        ∀ z ∈ T.erase a, z ∈ l ∧ p z := by
      intro z hz
      have g := h z (mem_of_mem_erase hz)
      exact ⟨(List.mem_cons.mp g.1).resolve_left (mem_erase.mp hz).1, g.2⟩
    have h := ih _ _ (strip P u) (strip N v) (dj.mono (erase_subset _ _) (erase_subset _ _))
    rw [Reach]
    by_cases x : a ∈ P
    · rw [sum_erase_eq_sub x, erase_eq_of_notMem (disjoint_left.mp dj x), id] at h
      exact .inr ⟨(u _ x).2, .inl (by convert h using 1; ring)⟩
    rw [erase_eq_of_notMem x] at h
    by_cases y : a ∈ N
    · rw [sum_erase_eq_sub y, id] at h
      exact .inr ⟨(v _ y).2, .inr (by convert h using 1; ring)⟩
    rw [erase_eq_of_notMem y] at h
    exact .inl h

def Picked (A B : Finset ℤ) : Prop :=
  ∀ z ∈ A, z ∉ B → ∃ P N : Finset ℤ,
    (∀ x ∈ P, x ∈ B ∧ z < x) ∧ (∀ x ∈ N, x ∈ B ∧ z < x) ∧
    Disjoint P N ∧ P.sum id - N.sum id = z

/-- Scan downwards. Every rejected entry uses strictly larger retained values. -/
theorem greedy (A : Finset ℤ) :
    ∃ B ⊆ A, AddDissociated (B : Set ℤ) ∧ Picked A B := by
  induction A using Finset.strongInductionOn with
  | _ A ih =>
    rcases A.eq_empty_or_nonempty with rfl | ne
    · exact ⟨∅, Subset.rfl, by simp, by simp [Picked]⟩
    let m := A.min' ne
    have ma : m ∈ A := min'_mem A ne
    obtain ⟨B, s, d, h⟩ := ih (A.erase m) (erase_ssubset ma)
    have sub : B ⊆ A := s.trans (erase_subset _ _)
    by_cases yes : AddDissociated (↑(insert m B) : Set ℤ)
    · refine ⟨_, insert_subset ma sub, yes, ?_⟩
      intro z hz no
      obtain ⟨P,N,u,v,j,e⟩ := h _ (mem_erase.mpr ⟨fun g => no (g ▸ mem_insert_self ..), hz⟩)
        (fun g => no (mem_insert_of_mem g))
      exact ⟨P,N,fun x a => ⟨mem_insert_of_mem (u x a).1,(u x a).2⟩,
        fun x a => ⟨mem_insert_of_mem (v x a).1,(v x a).2⟩, j, e⟩
    refine ⟨B, sub, d, ?_⟩
    intro z hz no
    by_cases e : z = m
    · subst z
      obtain ⟨P,N,u,v,j,eq⟩ := hit d yes
      exact ⟨P,N,fun x a => ⟨u a, min'_lt_of_mem_erase_min' A ne (s (u a))⟩,
        fun x a => ⟨v a, min'_lt_of_mem_erase_min' A ne (s (v a))⟩, j, eq⟩
    exact h z (mem_erase.mpr ⟨e,hz⟩) no

/-- Fill unused positions to obtain a sorted list of exactly k entries. -/
theorem cover {A : Finset ℤ} {k : ℕ} (dim : AtMost A k) (ak : k ≤ A.card) :
    ∃ l : List ℤ, l.length = k ∧ l.Pairwise (· < ·) ∧
      (∀ z ∈ l, z ∈ A) ∧ ∀ z ∈ A, z ∈ l ∨ Reach (z < ·) l z := by
  obtain ⟨B,s,d,h⟩ := greedy A
  have w : B.card ≤ k := by
    by_contra! bad
    obtain ⟨U, _, u, eq⟩ := exists_subsuperset_card_eq (empty_subset B) (n := k+1) (by simp) bad
    exact dim U (u.trans s) eq (fun _ a _ b g => d (Set.Subset.trans a (show (U : Set ℤ) ⊆ B from u))
      (Set.Subset.trans b (show (U : Set ℤ) ⊆ B from u)) g)
  obtain ⟨T,t,u,e⟩ := exists_subsuperset_card_eq s w ak
  let l := T.sort (· ≤ ·)
  have m (x : ℤ) : x ∈ l ↔ x ∈ T := by simp [l]
  refine ⟨l, by simp [l,e], (sortedLT_sort T).pairwise, fun z a => u ((m z).mp a), ?_⟩
  intro z hz
  by_cases a : z ∈ B
  · exact .inl ((m _).mpr (t a))
  obtain ⟨P,N,p,n,j,rfl⟩ := h z hz a
  exact .inr (reach l P N (fun x g => ⟨(m _).mpr (t (p x g).1), (p x g).2⟩)
    (fun x g => ⟨(m _).mpr (t (n x g).1), (n x g).2⟩) j)

end OddDegree
end

open Finset Function
open scoped Classical
noncomputable section
namespace OddDegree

open Small963
def Word := Reach (fun _ => True)
/-- A nontrivial relation, normalized on its first nonzero coefficient. -/
def Rel : List ℤ → Prop
  | [] => False
  | a :: l => Word l a ∨ Rel l

theorem negWord (l : List ℤ) (t : ℤ) : Word l (-t) ↔ Word l t := by
  induction l generalizing t with
  | nil => simp [Word, Reach]
  | cons a l ih =>
    unfold Word at *
    simp only [Reach, true_and, show -t-a = -(t+a) by ring,
      show -t+a = -(t-a) by ring, ih]
    tauto

theorem absWord (l : List ℤ) (t : ℤ) :
    Word (l.map abs) t ↔ Word l t := by
  induction l generalizing t with
  | nil => rfl
  | cons a l ih =>
    unfold Word at *
    simp only [List.map_cons, Reach, ih, true_and]
    rcases abs_choice a with h | h
    · rw [h]
    · rw [h, sub_neg_eq_add, ← sub_eq_add_neg]
      tauto

theorem notRel (l : List ℤ) (h : ¬ Rel l) :
    (l.map abs).toFinset.card = l.length ∧ AddDissociated (↑(l.map abs).toFinset : Set ℤ) := by
  induction l with
  | nil => simp
  | cons a l ih =>
    rw [Rel, not_or] at h
    obtain ⟨e,d⟩ := ih h.2
    let D := (l.map abs).toFinset
    have free : ¬ Word (l.map abs) |a| := by
      rw [absWord]
      rcases abs_choice a with g | g <;> rw [g]
      · exact h.1
      · exact mt (negWord l a).mp h.1
    have make (P N : Finset ℤ) (u : P ⊆ D) (v : N ⊆ D) (j : Disjoint P N)
        (p : P.sum id - N.sum id = |a|) : False := by
      apply free
      rw [← p]
      exact reach _ P N (fun _ m => ⟨List.mem_toFinset.mp (u m), trivial⟩)
        (fun _ m => ⟨List.mem_toFinset.mp (v m), trivial⟩) j
    have ne : |a| ∉ D := fun m => make {|a|} ∅ (singleton_subset_iff.mpr m)
      (empty_subset _) (by simp) (by simp)
    rw [List.map_cons, List.toFinset_cons, List.length_cons, card_insert_of_notMem ne, e]
    refine ⟨rfl, ?_⟩
    by_contra bad
    obtain ⟨P,N,u,v,j,p⟩ := hit d bad
    exact make P N u v j p

/-- The list may have either sign. Its magnitudes must belong to A. -/
theorem forced {A : Finset ℤ} {k : ℕ} (dim : AtMost A k) (l : List ℤ)
    (e : l.length = k+1) (s : ∀ z ∈ l, |z| ∈ A) : Rel l := by
  by_contra h
  obtain ⟨c,d⟩ := notRel _ h
  refine dim _ ?_ (c.trans e) d
  intro z hz
  obtain ⟨x,m,rfl⟩ := List.mem_map.mp (List.mem_toFinset.mp hz)
  exact s x m

/-- A full list of possible values has no repeated magnitudes at equality. -/
theorem fill {A : Finset ℤ} (l : List ℤ)
    (sub : ∀ z ∈ A, z ∈ l.map abs) (big : l.length ≤ A.card) :
    (∀ z ∈ l, |z| ∈ A) ∧ (l.map abs).Nodup := by
  have t : A ⊆ (l.map abs).toFinset := fun _ m => List.mem_toFinset.mpr (sub _ m)
  have e := List.toFinset_card_le (l := l.map abs)
  rw [List.length_map] at e
  have g := eq_of_subset_of_card_le t (e.trans big)
  have v := card_le_card t
  refine ⟨fun z m => g.symm ▸ List.mem_toFinset.mpr (List.mem_map.mpr ⟨z,m,rfl⟩), ?_⟩
  rw [List.card_toFinset] at v
  have r : (l.map abs).dedup = l.map abs := (List.dedup_sublist _).eq_of_length_le
    (by rw [List.length_map]; exact big.trans v)
  exact r ▸ List.nodup_dedup _

end OddDegree
end

open Finset Function
open scoped Classical
noncomputable section
namespace OddDegree

/- Fixed tuples from the greedy list. Each branch lemma enumerates all
ternary relations on one tuple, then rules out repetitions, inequalities
and (for four retained odd entries) violations of parity. -/
theorem ne_of_nodup {l : List ℤ} (h : l.Nodup) (i j : ℕ)
    (hi : i < l.length) (hj : j < l.length) (ne : i ≠ j) :
    l[i] ≠ l[j] := fun g => ne (h.getElem_inj_iff.mp g)

set_option maxHeartbeats 1900000 in
theorem branch3_0 (a b c : ℤ) (p : 0 < a) (q : a < b) (r : b < c)
    (nd : ([a, b, c, -a + b, -a + c, -b + c, -a - b + c].map abs).Nodup)
    (hr : Rel [a, c, -a + b, -a - b + c]) :
    3*a - 2*c = 0 ∨
    3*a - c = 0 := by
  simp only [Rel, Word, Reach, true_and, or_false] at hr
  rcases hr with ((((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | h)))
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 0 6 (by simp) (by simp) (by decide))
    change |a| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 0 3 (by simp) (by simp) (by decide))
    change |a| = |-a + b|
    rw [abs_eq_abs]
    omega
  · exact Or.inr (by omega)
  · exfalso
    apply (ne_of_nodup nd 3 5 (by simp) (by simp) (by decide))
    change |-a + b| = |-b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 1 6 (by simp) (by simp) (by decide))
    change |b| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 6 (by simp) (by simp) (by decide))
    change |-a + c| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inl (by omega)
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 5 6 (by simp) (by simp) (by decide))
    change |-b + c| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 3 6 (by simp) (by simp) (by decide))
    change |-a + b| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 3 6 (by simp) (by simp) (by decide))
    change |-a + b| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 1 4 (by simp) (by simp) (by decide))
    change |b| = |-a + c|
    rw [abs_eq_abs]
    omega

end OddDegree
end

open Finset
namespace OddDegree
set_option maxHeartbeats 1900000 in
theorem branch3_1 (a b c : ℤ) (p : 0 < a) (q : a < b) (r : b < c)
    (nd : ([a, b, c, -a + b, -a + c, -b + c, -a - b + c].map abs).Nodup)
    (hr : Rel [b, c, -a + b, -a - b + c]) :
    3*b - 2*c = 0 ∨
    3*b - c = 0 := by
  simp only [Rel, Word, Reach, true_and, or_false] at hr
  rcases hr with ((((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | h)))
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 1 6 (by simp) (by simp) (by decide))
    change |b| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 0 6 (by simp) (by simp) (by decide))
    change |a| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (by omega)
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 5 6 (by simp) (by simp) (by decide))
    change |-b + c| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 6 (by simp) (by simp) (by decide))
    change |-a + c| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 3 5 (by simp) (by simp) (by decide))
    change |-a + b| = |-b + c|
    rw [abs_eq_abs]
    omega
  · exact Or.inl (by omega)
  · exfalso
    apply (ne_of_nodup nd 0 3 (by simp) (by simp) (by decide))
    change |a| = |-a + b|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 3 6 (by simp) (by simp) (by decide))
    change |-a + b| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 3 6 (by simp) (by simp) (by decide))
    change |-a + b| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 1 4 (by simp) (by simp) (by decide))
    change |b| = |-a + c|
    rw [abs_eq_abs]
    omega

end OddDegree

open Finset
namespace OddDegree
set_option maxHeartbeats 1900000 in
theorem branch4_0 (a b c d : ℤ) (p : 0 < a) (q : a < b) (r : b < c) (s : c < d)
    (o1 : a % 2 = 1) (o2 : b % 2 = 1) (o3 : c % 2 = 1) (o4 : d % 2 = 1)
    (nd : ([a, b, c, d, -a - b + c, -a - b + d, -a - c + d, -b - c + d].map abs).Nodup)
    (hr : Rel [a, b, d, -a - b + c, -a - c + d]) :
    a - 2*b + 2*c - d = 0 ∨
    a + 2*b - 2*c + d = 0 ∨
    3*a - d = 0 ∨
    3*a + b - 2*d = 0 ∨
    3*a + 2*b - d = 0 := by
  simp only [Rel, Word, Reach, true_and, or_false] at hr
  rcases hr with (((((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)))) | ((((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | h))))
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 0 6 (by simp) (by simp) (by decide))
    change |a| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 0 4 (by simp) (by simp) (by decide))
    change |a| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inl (by omega))))
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inl (by omega)))
  · exfalso
    apply (ne_of_nodup nd 4 7 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exact Or.inl (by omega)
  · exfalso
    apply (ne_of_nodup nd 4 7 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (by omega))))
  · exact Or.inr (Or.inl (by omega))
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 6 (by simp) (by simp) (by decide))
    change |c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 5 6 (by simp) (by simp) (by decide))
    change |-a - b + d| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 5 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - b + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 5 (by simp) (by simp) (by decide))
    change |c| = |-a - b + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 1 4 (by simp) (by simp) (by decide))
    change |b| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 6 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 4 6 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega

end OddDegree

open Finset
namespace OddDegree
set_option maxHeartbeats 1900000 in
theorem branch4_1 (a b c d : ℤ) (p : 0 < a) (q : a < b) (r : b < c) (s : c < d)
    (o1 : a % 2 = 1) (o2 : b % 2 = 1) (o3 : c % 2 = 1) (o4 : d % 2 = 1)
    (nd : ([a, b, c, d, -a - b + c, -a - b + d, -a - c + d, -b - c + d].map abs).Nodup)
    (hr : Rel [a, b, d, -a - b + c, -b - c + d]) :
    3*b - d = 0 ∨
    a - 2*b - c + 2*d = 0 ∨
    a - b - 2*c + 2*d = 0 ∨
    a + 3*b - 2*d = 0 ∨
    2*a - b - 2*c + d = 0 ∨
    2*a + b - 2*c + d = 0 ∨
    2*a + 3*b - d = 0 := by
  simp only [Rel, Word, Reach, true_and, or_false] at hr
  rcases hr with (((((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)))) | ((((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | h))))
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 5 (by simp) (by simp) (by decide))
    change |c| = |-a - b + d|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 0 7 (by simp) (by simp) (by decide))
    change |a| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 0 4 (by simp) (by simp) (by decide))
    change |a| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 6 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega)))))
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 6 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exact Or.inl (by omega)
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inl (by omega))
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (by omega))))))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega))))))
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 7 (by simp) (by simp) (by decide))
    change |c| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 5 7 (by simp) (by simp) (by decide))
    change |-a - b + d| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 5 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - b + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 1 7 (by simp) (by simp) (by decide))
    change |b| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 1 4 (by simp) (by simp) (by decide))
    change |b| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inl (by omega))))
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inl (by omega)))
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 7 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 4 7 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega

end OddDegree

open Finset
namespace OddDegree
set_option maxHeartbeats 1900000 in
theorem branch4_2 (a b c d : ℤ) (p : 0 < a) (q : a < b) (r : b < c) (s : c < d)
    (o1 : a % 2 = 1) (o2 : b % 2 = 1) (o3 : c % 2 = 1) (o4 : d % 2 = 1)
    (nd : ([a, b, c, d, -a - b + c, -a - b + d, -a - c + d, -b - c + d].map abs).Nodup)
    (hr : Rel [a, c, -a - b + c, -a - c + d, -b - c + d]) :
    3*c - d = 0 ∨
    b + 3*c - 2*d = 0 ∨
    a - 2*b + c = 0 ∨
    a - b + 3*c - d = 0 ∨
    a - 3*c + 2*d = 0 ∨
    a + 3*c - 2*d = 0 ∨
    a + b - 3*c + d = 0 ∨
    2*a - 3*c + d = 0 ∨
    2*a + b + 3*c - 2*d = 0 ∨
    2*a + 2*b + c - d = 0 ∨
    3*a - c = 0 ∨
    3*a + b - c - d = 0 ∨
    3*a + b + c - d = 0 ∨
    3*a + 2*b + c - 2*d = 0 := by
  simp only [Rel, Word, Reach, true_and, or_false] at hr
  rcases hr with (((((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)))) | ((((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | h))))
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 5 (by simp) (by simp) (by decide))
    change |c| = |-a - b + d|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 0 7 (by simp) (by simp) (by decide))
    change |a| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 0 6 (by simp) (by simp) (by decide))
    change |a| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 0 4 (by simp) (by simp) (by decide))
    change |a| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (by omega)))))))))))))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega)))))))))))
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 1 4 (by simp) (by simp) (by decide))
    change |b| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega)))))
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega))))))
  · exact Or.inr (Or.inr (Or.inl (by omega)))
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 5 7 (by simp) (by simp) (by decide))
    change |-a - b + d| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 5 6 (by simp) (by simp) (by decide))
    change |-a - b + d| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inl (by omega))
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 5 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - b + d|
    rw [abs_eq_abs]
    omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega))))))))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega))))))))))))
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega)))))))
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 1 7 (by simp) (by simp) (by decide))
    change |b| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 5 (by simp) (by simp) (by decide))
    change |c| = |-a - b + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega)))))))))
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega))))))))))
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega)))))))))))))
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inl (by omega)
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inl (by omega))))
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 7 (by simp) (by simp) (by decide))
    change |c| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 6 (by simp) (by simp) (by decide))
    change |c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 5 (by simp) (by simp) (by decide))
    change |c| = |-a - b + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 7 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 4 7 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 4 6 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 6 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 6 7 (by simp) (by simp) (by decide))
    change |-a - c + d| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega

end OddDegree

open Finset
namespace OddDegree
set_option maxHeartbeats 1900000 in
theorem branch4_3 (a b c d : ℤ) (p : 0 < a) (q : a < b) (r : b < c) (s : c < d)
    (o1 : a % 2 = 1) (o2 : b % 2 = 1) (o3 : c % 2 = 1) (o4 : d % 2 = 1)
    (nd : ([a, b, c, d, -a - b + c, -a - b + d, -a - c + d, -b - c + d].map abs).Nodup)
    (hr : Rel [b, c, d, -a - b + c, -a - c + d]) :
    3*c - d = 0 ∨
    b - 3*c + 2*d = 0 ∨
    2*b - 3*c + d = 0 ∨
    a + 2*b - 2*c + d = 0 ∨
    2*a + 2*b + c - d = 0 := by
  simp only [Rel, Word, Reach, true_and, or_false] at hr
  rcases hr with (((((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)))) | ((((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | h))))
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 5 (by simp) (by simp) (by decide))
    change |c| = |-a - b + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 1 4 (by simp) (by simp) (by decide))
    change |b| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 5 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - b + d|
    rw [abs_eq_abs]
    omega
  · exact Or.inr (Or.inr (Or.inl (by omega)))
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 0 6 (by simp) (by simp) (by decide))
    change |a| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inl (by omega))))
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (by omega))))
  · exfalso; omega
  · exfalso; omega
  · exact Or.inl (by omega)
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 6 7 (by simp) (by simp) (by decide))
    change |-a - c + d| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 7 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 7 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 6 (by simp) (by simp) (by decide))
    change |c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 5 6 (by simp) (by simp) (by decide))
    change |-a - b + d| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inl (by omega))
  · exfalso
    apply (ne_of_nodup nd 0 4 (by simp) (by simp) (by decide))
    change |a| = |-a - b + c|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 6 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 4 6 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega

end OddDegree

open Finset
namespace OddDegree
set_option maxHeartbeats 1900000 in
theorem branch4_4 (a b c d : ℤ) (p : 0 < a) (q : a < b) (r : b < c) (s : c < d)
    (o1 : a % 2 = 1) (o2 : b % 2 = 1) (o3 : c % 2 = 1) (o4 : d % 2 = 1)
    (nd : ([a, b, c, d, -a - b + c, -a - b + d, -a - c + d, -b - c + d].map abs).Nodup)
    (hr : Rel [c, d, -a - b + d, -a - c + d, -b - c + d]) :
    3*c - d = 0 ∨
    a + b + 3*c - 3*d = 0 ∨
    a + b + 3*c - d = 0 ∨
    a + 2*b + 2*c - 3*d = 0 ∨
    a + 2*b + 2*c - d = 0 ∨
    2*a + b + 2*c - 3*d = 0 ∨
    2*a + b + 2*c - d = 0 ∨
    2*a + 2*b + c - 3*d = 0 ∨
    2*a + 2*b + 3*c - 3*d = 0 := by
  simp only [Rel, Word, Reach, true_and, or_false] at hr
  rcases hr with (((((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)))) | ((((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | (h | h | h) | (h | h | h))) | (((h | h | h) | (h | h | h) | (h | h | h)) | ((h | h | h) | h))))
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 7 (by simp) (by simp) (by decide))
    change |c| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 6 (by simp) (by simp) (by decide))
    change |c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 5 (by simp) (by simp) (by decide))
    change |c| = |-a - b + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (by omega))))))))
  · exfalso
    apply (ne_of_nodup nd 0 6 (by simp) (by simp) (by decide))
    change |a| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 1 7 (by simp) (by simp) (by decide))
    change |b| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inl (by omega)
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega))))))))
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inl (by omega))
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 0 7 (by simp) (by simp) (by decide))
    change |a| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 2 5 (by simp) (by simp) (by decide))
    change |c| = |-a - b + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inl (by omega))))
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega))))))
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 7 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 4 7 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso
    apply (ne_of_nodup nd 4 6 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 4 6 (by simp) (by simp) (by decide))
    change |-a - b + c| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inl (by omega)))
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega)))))
  · exfalso; omega
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inr (Or.inl (by omega)))))))
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 2 5 (by simp) (by simp) (by decide))
    change |c| = |-a - b + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 5 7 (by simp) (by simp) (by decide))
    change |-a - b + d| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 5 6 (by simp) (by simp) (by decide))
    change |-a - b + d| = |-a - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso; omega
  · exfalso
    apply (ne_of_nodup nd 6 7 (by simp) (by simp) (by decide))
    change |-a - c + d| = |-b - c + d|
    rw [abs_eq_abs]
    omega
  · exfalso; omega

end OddDegree

open Finset Small963
namespace OddDegree

/- Combine the necessary equalities from the preceding branch lemmas. -/
set_option maxHeartbeats 5000000 in
theorem forbid3 (a b c : ℤ) (p : 0 < a) (q : a < b) (r : b < c)
    (nd : ([a, b, c, -a + b, -a + c, -b + c, -a - b + c].map abs).Nodup)
    (h0 : Rel [a, c, -a + b, -a - b + c])
    (h1 : Rel [b, c, -a + b, -a - b + c])
    : False := by
  rcases branch3_0 a b c p q r nd h0 with g0 | g0
  · rcases branch3_1 a b c p q r nd h1 with g1 | g1
    · omega
    · omega
  · rcases branch3_1 a b c p q r nd h1 with g1 | g1
    · apply (ne_of_nodup nd 0 3 (by simp) (by simp) (by decide)); change |a| = |-a + b|; rw [abs_eq_abs]; omega
    · omega

set_option maxHeartbeats 3000000 in
theorem bound3 {A : Finset ℤ} (pos : ∀ x ∈ A, 0 < x)
    (dim : AtMost A 3) : A.card ≤ 6 := by
  by_contra! big
  obtain ⟨l,h0,lt,sub,all⟩ := cover dim (by omega)
  obtain ⟨a,l,rfl,h1⟩ := List.length_eq_succ_iff.mp h0
  obtain ⟨b,l,rfl,h2⟩ := List.length_eq_succ_iff.mp h1
  obtain ⟨c,l,rfl,h3⟩ := List.length_eq_succ_iff.mp h2
  obtain rfl := List.length_eq_zero_iff.mp h3
  simp only [List.pairwise_cons, List.mem_cons, List.not_mem_nil, or_false, forall_eq_or_imp,
    forall_eq] at lt
  have p := pos a (sub a (by simp))
  have q : a < b := by tauto
  have r : b < c := by tauto
  have contain : ∀ z ∈ A, z ∈ [a, b, c, -a + b, -a + c, -b + c, -a - b + c].map abs := by
    intro z hz
    have zp := pos z hz
    have eq (u : ℤ) : z = |u| ↔ z = u ∨ z = -u := by
      simpa only [abs_of_pos zp] using (abs_eq_abs (a := z) (b := u))
    simp only [List.map_cons, List.map_nil, List.mem_cons, List.not_mem_nil, or_false, eq]
    have m := all z hz
    simp only [List.mem_cons, List.not_mem_nil, or_false, Reach] at m
    omega
  obtain ⟨mem,nd⟩ := fill _ contain big
  apply forbid3 a b c p q r nd
  · apply forced dim _ rfl
    intro z hz
    apply mem
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hz ⊢
    tauto
  · apply forced dim _ rfl
    intro z hz
    apply mem
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hz ⊢
    tauto

end OddDegree

open Finset Small963
namespace OddDegree

/- Combine the necessary equalities from the preceding branch lemmas. -/
set_option maxHeartbeats 5000000 in
theorem forbid4 (a b c d : ℤ) (p : 0 < a) (q : a < b) (r : b < c) (s : c < d)
    (o1 : a % 2 = 1) (o2 : b % 2 = 1) (o3 : c % 2 = 1) (o4 : d % 2 = 1)
    (nd : ([a, b, c, d, -a - b + c, -a - b + d, -a - c + d, -b - c + d].map abs).Nodup)
    (h0 : Rel [a, b, d, -a - b + c, -a - c + d])
    (h1 : Rel [a, b, d, -a - b + c, -b - c + d])
    (h2 : Rel [a, c, -a - b + c, -a - c + d, -b - c + d])
    (h3 : Rel [b, c, d, -a - b + c, -a - c + d])
    (h4 : Rel [c, d, -a - b + d, -a - c + d, -b - c + d])
    : False := by
  rcases branch4_0 a b c d p q r s o1 o2 o3 o4 nd h0 with g0 | g0 | g0 | g0 | g0
  · rcases branch4_3 a b c d p q r s o1 o2 o3 o4 nd h3 with g1 | g1 | g1 | g1 | g1
    · omega
    · apply (ne_of_nodup nd 0 7 (by simp) (by simp) (by decide)); change |a| = |-b - c + d|; rw [abs_eq_abs]; omega
    · omega
    · omega
    · rcases branch4_4 a b c d p q r s o1 o2 o3 o4 nd h4 with g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
  · rcases branch4_4 a b c d p q r s o1 o2 o3 o4 nd h4 with g1 | g1 | g1 | g1 | g1 | g1 | g1 | g1 | g1
    · omega
    · rcases branch4_2 a b c d p q r s o1 o2 o3 o4 nd h2 with g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
    · omega
    · omega
    · omega
    · omega
    · omega
    · omega
    · rcases branch4_1 a b c d p q r s o1 o2 o3 o4 nd h1 with g2 | g2 | g2 | g2 | g2 | g2 | g2
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
  · rcases branch4_3 a b c d p q r s o1 o2 o3 o4 nd h3 with g1 | g1 | g1 | g1 | g1
    · omega
    · rcases branch4_2 a b c d p q r s o1 o2 o3 o4 nd h2 with g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2
      · omega
      · omega
      · apply (ne_of_nodup nd 4 5 (by simp) (by simp) (by decide)); change |-a - b + c| = |-a - b + d|; rw [abs_eq_abs]; omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
    · rcases branch4_2 a b c d p q r s o1 o2 o3 o4 nd h2 with g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
    · omega
    · omega
  · rcases branch4_1 a b c d p q r s o1 o2 o3 o4 nd h1 with g1 | g1 | g1 | g1 | g1 | g1 | g1
    · omega
    · rcases branch4_2 a b c d p q r s o1 o2 o3 o4 nd h2 with g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
    · omega
    · omega
    · rcases branch4_3 a b c d p q r s o1 o2 o3 o4 nd h3 with g2 | g2 | g2 | g2 | g2
      · omega
      · omega
      · rcases branch4_2 a b c d p q r s o1 o2 o3 o4 nd h2 with g3 | g3 | g3 | g3 | g3 | g3 | g3 | g3 | g3 | g3 | g3 | g3 | g3 | g3
        · omega
        · omega
        · omega
        · omega
        · omega
        · omega
        · omega
        · omega
        · omega
        · omega
        · omega
        · omega
        · omega
        · omega
      · omega
      · omega
    · omega
    · omega
  · rcases branch4_3 a b c d p q r s o1 o2 o3 o4 nd h3 with g1 | g1 | g1 | g1 | g1
    · rcases branch4_1 a b c d p q r s o1 o2 o3 o4 nd h1 with g2 | g2 | g2 | g2 | g2 | g2 | g2
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
    · rcases branch4_4 a b c d p q r s o1 o2 o3 o4 nd h4 with g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
    · rcases branch4_4 a b c d p q r s o1 o2 o3 o4 nd h4 with g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2 | g2
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
      · omega
    · omega
    · omega

set_option maxHeartbeats 3000000 in
theorem bound4 {A : Finset ℤ} (pos : ∀ x ∈ A, 0 < x) (odd : ∀ z ∈ A, Odd z)
    (dim : AtMost A 4) : A.card ≤ 7 := by
  by_contra! big
  obtain ⟨l,h0,lt,sub,all⟩ := cover dim (by omega)
  obtain ⟨a,l,rfl,h1⟩ := List.length_eq_succ_iff.mp h0
  obtain ⟨b,l,rfl,h2⟩ := List.length_eq_succ_iff.mp h1
  obtain ⟨c,l,rfl,h3⟩ := List.length_eq_succ_iff.mp h2
  obtain ⟨d,l,rfl,h4⟩ := List.length_eq_succ_iff.mp h3
  obtain rfl := List.length_eq_zero_iff.mp h4
  simp only [List.pairwise_cons, List.mem_cons, List.not_mem_nil, or_false, forall_eq_or_imp,
    forall_eq] at lt
  have p := pos a (sub a (by simp))
  have q : a < b := by tauto
  have r : b < c := by tauto
  have s : c < d := by tauto
  have o1 := Int.odd_iff.mp (odd a (sub a (by simp)))
  have o2 := Int.odd_iff.mp (odd b (sub b (by simp)))
  have o3 := Int.odd_iff.mp (odd c (sub c (by simp)))
  have o4 := Int.odd_iff.mp (odd d (sub d (by simp)))
  have contain : ∀ z ∈ A, z ∈ [a, b, c, d, -a - b + c, -a - b + d, -a - c + d, -b - c + d].map abs := by
    intro z hz
    have zp := pos z hz
    have eq (u : ℤ) : z = |u| ↔ z = u ∨ z = -u := by
      simpa only [abs_of_pos zp] using (abs_eq_abs (a := z) (b := u))
    simp only [List.map_cons, List.map_nil, List.mem_cons, List.not_mem_nil, or_false, eq]
    have m := all z hz
    simp only [List.mem_cons, List.not_mem_nil, or_false, Reach] at m
    have oz := Int.odd_iff.mp (odd z hz)
    omega
  obtain ⟨mem,nd⟩ := fill _ contain big
  apply forbid4 a b c d p q r s o1 o2 o3 o4 nd
  · apply forced dim _ rfl
    intro z hz
    apply mem
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hz ⊢
    tauto
  · apply forced dim _ rfl
    intro z hz
    apply mem
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hz ⊢
    tauto
  · apply forced dim _ rfl
    intro z hz
    apply mem
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hz ⊢
    tauto
  · apply forced dim _ rfl
    intro z hz
    apply mem
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hz ⊢
    tauto
  · apply forced dim _ rfl
    intro z hz
    apply mem
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hz ⊢
    tauto

end OddDegree

open Finset Function
open scoped Classical
noncomputable section
namespace OddDegree

open Small963

/-- Every fourteen positive integers contain five with distinct subset sums. -/
theorem five_int {A : Finset ℤ} (pos : ∀ a ∈ A, 0 < a) (big : 14 ≤ A.card) :
    ∃ D ⊆ A, D.card = 5 ∧ AddDissociated (D : Set ℤ) := by
  by_contra! h
  have ne : A.Nonempty := card_pos.mp (by omega)
  obtain ⟨B,bc,bp,bd,x,m,o⟩ := remove_common_factor (k := 4) ne pos h
  have l := bound3 (fun z hz => bp z (mem_filter.mp hz).1) (even_part bd m o)
  have u := bound4 (A := B.filter Odd) (fun z hz => bp z (mem_filter.mp hz).1)
    (fun z hz => (mem_filter.mp hz).2) (fun D ds => bd D (ds.trans (filter_subset _ _)))
  have e := card_filter_add_card_filter_not (s := B) Odd
  omega

/-- The exact fifth threshold, upper bound. -/
theorem five_real {A : Finset ℝ} (pos : ∀ a ∈ A, 0 < a) (big : 14 ≤ A.card) :
    ∃ D ⊆ A, D.card = 5 ∧ AddDissociated (D : Set ℝ) := by
  obtain ⟨B,e,p,transfer⟩ := integer_model pos
  obtain ⟨S,s,c,d⟩ := five_int p (by omega)
  obtain ⟨D,u,v,h⟩ := transfer S s d
  exact ⟨D,u,v.trans c,h⟩

#print axioms five_real

end OddDegree
end

open Finset Function
open scoped Classical
noncomputable section
namespace OddDegree

/-- Every set bit is a subset sum using elements already selected in D. -/
def Tracks (D R : Finset ℤ) (p : ℕ) : Prop :=
  ∀ i : ℕ, p.testBit i = true → ∃ S : Finset ℤ, S ⊆ D ∧
    (∀ z ∈ S, z ∉ R) ∧ (∑ z ∈ S, z) = (i : ℤ)

/-- Branch on whether a new value is used. A collision rules out that branch. -/
def exclude : List ℕ → ℕ → ℕ → Bool
  | [], k, _ => decide (0 < k)
  | _ :: _, 0, _ => false
  | x :: xs, k + 1, p =>
    exclude xs (k+1) p &&
    (if p &&& (p <<< x) = 0 then exclude xs k (p ||| (p <<< x)) else true)

variable {D R : Finset ℤ} {p x : ℕ}

theorem track_shift (h : Tracks D R p) (hR : R ⊆ D) (hx : (x : ℤ) ∈ R)
    (i : ℕ) (hi : (p <<< x).testBit i = true) :
    ∃ S : Finset ℤ, S ⊆ D ∧ (∀ z ∈ S, z ∉ R.erase (x : ℤ)) ∧
      (∑ z ∈ S, z) = (i : ℤ) ∧ (x : ℤ) ∈ S := by
  simp only [Nat.testBit_shiftLeft, Bool.and_eq_true, decide_eq_true_eq] at hi
  obtain ⟨S, s, n, e⟩ := h (i - x) hi.2
  have out : (x : ℤ) ∉ S := fun m => n _ m hx
  refine ⟨insert (x : ℤ) S, insert_subset (hR hx) s, ?_, ?_, mem_insert_self ..⟩
  · intro z hz hm
    rcases mem_insert.mp hz with rfl | hz
    · exact notMem_erase _ _ hm
    · exact n _ hz (mem_of_mem_erase hm)
  · rw [sum_insert out, e, Int.natCast_sub hi.1]
    omega

theorem track_step (d : AddDissociated (D : Set ℤ)) (h : Tracks D R p)
    (hR : R ⊆ D) (hx : (x : ℤ) ∈ R) :
    p &&& (p <<< x) = 0 ∧ Tracks D (R.erase (x : ℤ)) (p ||| (p <<< x)) := by
  constructor
  · apply Nat.eq_of_testBit_eq
    intro i
    simp only [Nat.testBit_and, Nat.zero_testBit]
    cases e : p.testBit i <;> cases f : (p <<< x).testBit i <;> try rfl
    obtain ⟨S, s, n, a⟩ := h i e
    obtain ⟨T, t, _, b, m⟩ := track_shift h hR hx i f
    have eq : S = T := d (x₁ := S) (x₂ := T) s t (a.trans b.symm)
    exact (n _ (eq.symm ▸ m) hx).elim
  · intro i hi
    rw [Nat.testBit_or, Bool.or_eq_true] at hi
    rcases hi with hi | hi
    · obtain ⟨S, s, n, a⟩ := h i hi
      exact ⟨S, s, fun z hz m => n z hz (mem_of_mem_erase m), a⟩
    · obtain ⟨S, s, n, a, _⟩ := track_shift h hR hx i hi
      exact ⟨S, s, n, a⟩

theorem exclude_sound (d : AddDissociated (D : Set ℤ)) (xs : List ℕ) (k p : ℕ)
    (check : exclude xs k p = true) (R : Finset ℤ) (s : R ⊆ D)
    (rem : ∀ z ∈ R, ∃ u ∈ xs, (u : ℤ) = z) (h : Tracks D R p) :
    R.card < k := by
  induction xs generalizing k p R with
  | nil =>
    have e : R = ∅ := eq_empty_iff_forall_notMem.mpr fun z hz => by
      obtain ⟨u, hu, _⟩ := rem z hz
      simp at hu
    simpa [e] using (of_decide_eq_true check : 0 < k)
  | cons x xs ih =>
    cases k with
    | zero => simp [exclude] at check
    | succ k =>
      rw [exclude, Bool.and_eq_true] at check
      have sub (z : ℤ) (m : z ∈ R) (ne : z ≠ (x : ℤ)) : ∃ u ∈ xs, (u : ℤ) = z := by
        obtain ⟨u, hu, rfl⟩ := rem z m
        rcases List.mem_cons.mp hu with rfl | hu
        · exact (ne rfl).elim
        · exact ⟨u, hu, rfl⟩
      by_cases hx : (x : ℤ) ∈ R
      · obtain ⟨e, tr⟩ := track_step d h s hx
        have b := check.2
        rw [if_pos e] at b
        have t := ih k _ b (R.erase (x : ℤ)) ((erase_subset _ _).trans s)
          (fun z m => sub z (mem_of_mem_erase m) (mem_erase.mp m).1) tr
        rw [card_erase_of_mem hx] at t
        omega
      · exact ih _ _ check.1 R s (fun z hz => sub z hz fun he => hx (he ▸ hz)) h

theorem size_bound (xs : List ℕ) (k : ℕ)
    (check : exclude xs k 1 = true) (sub : D ⊆ (xs.map Nat.cast).toFinset)
    (d : AddDissociated (D : Set ℤ)) : D.card < k := by
  apply exclude_sound d xs k 1 check D (Subset.refl _)
  · intro z hz
    simpa only [List.mem_toFinset, List.mem_map] using sub hz
  · intro i hi
    have eq : 0 = i := by
      have h : Nat.testBit (2 ^ 0) i = true := by simpa using hi
      simpa only [Nat.testBit_two_pow, decide_eq_true_eq] using h
    exact ⟨∅, empty_subset _, by simp, by simp [← eq]⟩


theorem takeBoth (x k p : ℕ) (xs : List ℕ)
    (h : exclude xs (k+1) p = true)
    (hh : exclude xs k (p ||| (p <<< x)) = true) :
    exclude (x :: xs) (k+1) p = true := by
  simp [exclude, h, hh]

theorem skipHit (x k p : ℕ) (xs : List ℕ)
    (h : exclude xs (k+1) p = true)
    (hh : p &&& (p <<< x) ≠ 0) :
    exclude (x :: xs) (k+1) p = true := by
  simp [exclude, h, hh]

set_option maxRecDepth 5000
set_option maxHeartbeats 800000

private def v7_0 : List ℕ := [13, 11, 9, 7, 5, 3, 1]

private def v7_1 : List ℕ := [11, 9, 7, 5, 3, 1]

private def v7_2 : List ℕ := [9, 7, 5, 3, 1]

private def v7_3 : List ℕ := [7, 5, 3, 1]

private def v7_4 : List ℕ := [5, 3, 1]

private def v7_5 : List ℕ := [3, 1]

private def v7_6 : List ℕ := [1]

private def v7_7 : List ℕ := []

private theorem part7_1 : exclude v7_0 5 1 = true := by decide +kernel

def example7 : Finset ℤ := (v7_0.map Nat.cast).toFinset

theorem witness7 : example7.card = 7 ∧ (∀ a ∈ example7, 0 < a ∧ Odd a) ∧
    ∀ S ⊆ example7, AddDissociated (S : Set ℤ) → S.card ≤ 4 := by
  refine ⟨by decide +kernel, ?_, fun _ sub d => Nat.le_of_lt_succ
    (size_bound v7_0 5 part7_1 sub d)⟩
  intro a ha
  simp [example7, v7_0] at ha
  rcases ha with rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> norm_num [Int.odd_iff]

#print axioms witness7

private def v13_0 : List ℕ := [15, 13, 12, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1]

private def v13_1 : List ℕ := [13, 12, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1]

private def v13_2 : List ℕ := [12, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1]

private def v13_3 : List ℕ := [10, 9, 8, 7, 6, 5, 4, 3, 2, 1]

private def v13_4 : List ℕ := [9, 8, 7, 6, 5, 4, 3, 2, 1]

private def v13_5 : List ℕ := [8, 7, 6, 5, 4, 3, 2, 1]

private def v13_6 : List ℕ := [7, 6, 5, 4, 3, 2, 1]

private def v13_7 : List ℕ := [6, 5, 4, 3, 2, 1]

private def v13_8 : List ℕ := [5, 4, 3, 2, 1]

private def v13_9 : List ℕ := [4, 3, 2, 1]

private def v13_10 : List ℕ := [3, 2, 1]

private def v13_11 : List ℕ := [2, 1]

private def v13_12 : List ℕ := [1]

private def v13_13 : List ℕ := []

private theorem part13_1 : exclude v13_2 5 1 = true := by decide +kernel

private theorem part13_2 : exclude v13_2 4 8193 = true := by decide +kernel

private theorem part13_3 : exclude v13_1 5 1 = true := takeBoth 13 4 1 v13_2 part13_1 part13_2

private theorem part13_4 : exclude v13_1 4 32769 = true := by decide +kernel

private theorem part13_5 : exclude v13_0 5 1 = true := takeBoth 15 4 1 v13_1 part13_3 part13_4

def example13 : Finset ℤ := (v13_0.map Nat.cast).toFinset

theorem witness13 : example13.card = 13 ∧ (∀ a ∈ example13, 0 < a) ∧
    ∀ S ⊆ example13, AddDissociated (S : Set ℤ) → S.card ≤ 4 := by
  refine ⟨by decide +kernel, ?_, fun _ sub d => Nat.le_of_lt_succ
    (size_bound v13_0 5 part13_5 sub d)⟩
  intro a ha
  simp [example13, v13_0] at ha
  rcases ha with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> norm_num

#print axioms witness13

end OddDegree
end

open Finset Function
open scoped Classical
noncomputable section
namespace OddDegree

theorem real_example (A : Finset ℤ) (k : ℕ) (pos : ∀ a ∈ A, 0 < a)
    (h : ∀ S ⊆ A, AddDissociated (S : Set ℤ) → S.card ≤ k) :
    ∃ B : Finset ℝ, B.card = A.card ∧ (∀ x ∈ B, 0 < x) ∧
      ∀ T ⊆ B, AddDissociated (T : Set ℝ) → T.card ≤ k := by
  let f : ℤ → ℝ := fun z => z
  have inj : Injective f := by intro x y e; exact_mod_cast (show (x : ℝ) = y from e)
  refine ⟨A.image f, card_image_of_injective _ inj, ?_, ?_⟩
  · intro x m
    obtain ⟨z,hz,rfl⟩ := mem_image.mp m
    exact Int.cast_pos.mpr (pos z hz)
  intro T sub d
  obtain ⟨S,s,rfl⟩ := subset_image_iff.mp sub
  rw [card_image_of_injective _ inj]
  apply h _ s
  intro P p N n e
  have t : P.image f = N.image f := by
    apply d (show (↑(P.image f) : Set ℝ) ⊆ ↑(S.image f) from image_subset_image (show P ⊆ S from p))
      (show (↑(N.image f) : Set ℝ) ⊆ ↑(S.image f) from image_subset_image (show N ⊆ S from n))
    change (∑ a ∈ P.image f, a) = ∑ a ∈ N.image f, a
    rw [sum_image inj.injOn, sum_image inj.injOn]
    change (∑ a ∈ P, a) = ∑ a ∈ N, a at e
    simpa [f] using congrArg f e
  exact Subset.antisymm ((image_subset_image_iff_of_injOn inj.injOn (show P ⊆ S from p)
    (show N ⊆ S from n)).mp t.subset) ((image_subset_image_iff_of_injOn inj.injOn
      (show N ⊆ S from n) (show P ⊆ S from p)).mp t.symm.subset)

/-- Five is forced from fourteen positive real numbers. Thirteen may fail. -/
theorem fifth_threshold :
    (∀ A : Finset ℝ, (∀ a ∈ A, 0 < a) → 14 ≤ A.card →
      ∃ D ⊆ A, D.card = 5 ∧ AddDissociated (D : Set ℝ)) ∧
    (∃ B : Finset ℝ, B.card = 13 ∧ (∀ x ∈ B, 0 < x) ∧
      ∀ T ⊆ B, AddDissociated (T : Set ℝ) → T.card ≤ 4) := by
  refine ⟨fun _ => five_real, ?_⟩
  obtain ⟨B,e,p,h⟩ := real_example example13 4 witness13.2.1 witness13.2.2
  exact ⟨B,e.trans witness13.1,p,h⟩

#print axioms fifth_threshold

end OddDegree
end
