# Fourteen positive real numbers force five distinct-sum generators

**PROVED.** The fifth threshold in this project's notation is $m_5=14$. Among any fourteen distinct positive real numbers there are five with 32 distinct subset sums, including the empty sum. The thirteen numbers

$$1,2,3,4,5,6,7,8,9,10,12,13,15$$

show sharpness. [FifthThreshold.lean](FifthThreshold.lean) proves both directions in `OddDegree.fifth_threshold`. It uses Mathlib's `AddDissociated` predicate. This resolves the fifth-threshold question in [Dissociated subsets of small sets](https://fabianarevalo.com/dissociated-subsets), section 5 and the open questions. The uniform logarithmic bound in [Erdős #963](https://www.erdosproblems.com/963) remains outside the scope of this proof.

## Proof

**Integer model.** Work on the finite set of all subset sums. Choose a dilation that separates distinct sums by at least one. Take sufficiently many positive integer multiples of this dilation and record which third of a unit interval contains each fractional part. Two multiples give the same record. Subtract their integer parts pointwise, taking the later multiple first. This gives a strictly increasing map within $1/3$ of a common positive scaling. Whenever $u+v=w$ among these sums, the discrepancy after mapping is an integer of absolute value less than one, hence zero. Every equality of subset sums survives. It suffices to find five generators among the resulting positive integers.

**Parity split.** The dimension of a finite set is the maximum size of a dissociated subset. Divide out the common gcd. In dimension at most four, the even part has dimension at most three, since any odd element extends a dissociated set of evens. The bounds below leave room for at most six evens and seven odds.

**Descending greedy selection.** Scan from largest to smallest and retain an element when it preserves dissociation. Each rejection $x$ is a signed sum of retained elements strictly greater than $x$, with coefficients in $\{-1,0,1\}$. Pad the retained set to the dimension cap if needed. This preserves the cover by larger elements.

- In dimension at most three, write the sorted padded list as $a<b<c$. The only possible rejected values are $b-a,c-a,c-b,|c-b-a|$.
- For odd inputs in dimension at most four, write $a<b<c<d$. A rejected value needs an odd number of terms. One term cannot work. From any triple $u<v<w$ only $|w-u-v|$ can be smaller than $u$. Thus there are four slots.

In either case, equality in this first count requires all listed absolute values to be positive and pairwise distinct. Here is a short way to check the last step. Give the labels the following zero-based indices, before taking absolute values.

| Dimension cap | Ordered labels |
|---|---|
| 3 | $a,b,c,b-a,c-a,c-b,c-b-a$ |
| 4, odd | $a,b,c,d,c-a-b,d-a-b,d-a-c,d-b-c$ |

Each tuple below must have a nonzero ternary relation if the dimension cap holds. Signs can be absorbed into its coefficients.

| Cap | Tuples of label indices |
|---|---|
| 3 | `0236`, `1236` |
| 4, odd | `01346`, `01347`, `02467`, `12346`, `23567` |

The `branch3_` and `branch4_` lemmas fix the first nonzero coefficient to $1$, enumerate the rest and eliminate equalities incompatible with order, distinctness or parity. For example, `0236` leaves $3a=2c$ or $3a=c$. The other tuple leaves $3b=2c$ or $3b=c$. Together with $a<b$ this forces $b=2a$, duplicating the label $b-a$. For the odd case the five lists of possible equations have lengths 5, 7, 14, 5 and 9. `forbid4` combines them by integer linear arithmetic. Every branch ends in a contradiction. This proves the bounds six and seven, hence the upper bound of thirteen on the total size.

**Witness.** The formal checker stores attainable subset sums as bits. For a new generator $x$, any overlap of the bit set with its shift by $x$ certifies a collision. `exclude_sound` justifies pruning and `witness13` checks the example by kernel reduction. The file also checks the seven odd numbers from 1 to 13, so the odd bound is sharp.

## Reproduction

From this directory with Elan available, use the pinned Lean 4.33.1 and Mathlib revision in `lakefile.toml`.

```sh
lake update
lake exe cache get
lake env lean -DautoImplicit=false -DrelaxedAutoImplicit=false -DwarningAsError=true -o FifthThreshold.olean FifthThreshold.lean
lake env leanchecker --verbose FifthThreshold
```

The final axiom report for `OddDegree.fifth_threshold` contains only `propext`, `Classical.choice` and `Quot.sound`. The proof is self-contained apart from Mathlib. No external solver or certificate generator is required to verify it. The finite checks use `decide +kernel`.

## Attribution

[The project notes](https://github.com/farev/Matematica/blob/main/conjectures/dissociated-subsets/README.md) credit BAKKAOUI for the thirteen-element witness. Fabian Arevalo formulated the threshold question and gave the four-generator case. The [Plasma project](https://erdosproblems.ai/wiki/research/erdos_963/positive_seven) also gives the sharp four-generator threshold. [NoelSilva's earlier Note A](https://github.com/sivouyair/erdos-963-dissociation/blob/main/notes/A.pdf), pp. 1–2, proposes the same bound of thirteen using an odd residue-class argument. We learned of that proposal after developing the descending-selection proof. We make no priority claim.

Tanmay Patil (Macedon, `@TanmayPatil-1`) directed the project. OpenAI Codex developed the argument, generated the finite case splits with Python and Z3, wrote the Lean implementation and ran the checks. Lean verifies every retained implication, including the generated case splits. The integer-model and parity lemmas adapt our earlier work on the positive variant of #963.
