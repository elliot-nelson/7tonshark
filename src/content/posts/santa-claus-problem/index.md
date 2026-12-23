---
title: The Santa Claus Problem
description: Santa, nine reindeer, ten elves, and a 30-year-old bug. Modeling a classic concurrency puzzle in TLA+, finding the flaw in the original solution, and fixing it.
date: 2026-12-23
tags: [distributedsystems]
cardImage: ./santa.png
---

Santa Claus is sleeping in his study at the North Pole, and has left strict instructions for his elves, since he wants to be well-rested for Christmas. Santa should be woken up only if:

1. All nine reindeer are back from their vacation in the South Pacific, _or_
2. Three elves are having trouble making toys and need help.

If _fewer_ than three elves are having problems, they should wait until they have a group of three, so Santa can help them all in one visit. If _more_ than three are having a problem, the remaining elves should wait outside until they can assemble their own group of three _and_ the three elves already in Santa's study have returned.

The reindeer are really enjoying their vacation, and are going to wait until the last possible moment to return. So, if all nine reindeer _and_ three elves are waiting when Santa wakes up, the reindeer go first -- delivering toys takes priority, and the elves will have to wait until the presents are out the door. Whichever reindeer gets back last has to go wake Santa up; the rest hang out in the warming hut until it's time to be harnessed.

Implement Santa using concurrent threads for Santa, his 9 reindeer, and 10 elves.

<div class="borderless">

![Santa, the 9 reindeer and 10 elves](./santa.svg)

</div>

## An exercise in concurrency

This story is the **Santa Claus Problem**, introduced by John Trono in his short 1994 paper [A new exercise in concurrency](https://doi.org/10.1145/187387.187391). Trono wanted a harder exercise for students than the usual mutual exclusion problems, so he invented this one, involving several different actors doing different kinds of work. He also included his own solution, built out of semaphores, in a mix of C and pseudocode.

Four years later, in a paper titled [How to solve the Santa Claus problem](https://onlinelibrary.wiley.com/doi/10.1002/(SICI)1096-9128(199805)10:6%3C485::AID-CPE329%3E3.0.CO;2-2), Mordechai Ben-Ari talks about this problem and asserts that Trono's original solution is incorrect:

> His solution is incorrect because it assumes that a process released from waiting on a semaphore will necessarily be scheduled for execution.

Let's build a _system model_ of the algorithm Trono provided in the modelling language [TLA+](https://lamport.azurewebsites.net/tla/tla.html), and see if we can reproduce Ben-Ari's issue. Instead of describing an algorithm as a series of steps, we'll use mathematical formulas that describe valid state transitions, and then combine them together into a complete state machine representing the algorithm. Using this state machine, we can use the **TLC** model checker to determine if every reachable state of the system is a valid one, or if there are ways to get into an invalid state.

## A simple model

Let's start by declaring some variables, which we'll use as our model of the state of the North Pole.

```tla
VARIABLES santa,   \* "sleeping"|"consulting"|"delivering"
          hut,     \* number of reindeer in warming hut
          sleigh,  \* number of reindeer harnessed to the sleigh
          stuck,   \* number of elves waiting to see Santa
          study    \* number of elves in Santa's study
```

Now let's describe some state machine steps for Santa. First, if Santa is asleep, and all 9 reindeer are in the hut, the next state should be Santa delivering toys on his sleigh.

```tla
DeliverToys ==
    /\ santa = "sleeping"
    /\ hut = 9
    /\ santa' = "delivering"
    /\ hut' = 0
    /\ sleigh' = 9
    /\ UNCHANGED <<stuck, study>>
```

This might look a bit unusual if you've never seen TLA+ before. The series of `/\` (an ASCII symbol intended to look like the logical AND operator) mean "all of these are true". If you were to read this declaration aloud in English, it might be something like: "If Santa started out sleeping, and there were 9 reindeer in the hut, and in the next step, Santa was delivering toys, and there were 9 reindeer attached to the sleigh and 0 in the hut, and there were no changes to the number of elves stuck or in the study, that's a valid DeliverToys state transition".

You'll notice that we don't always have to declare the _current_ state of every value for a step -- DeliverToys is valid whether there are 0, 1, 2, or 10 elves stuck waiting for help. But we always have to declare the _next_ state (e.g. `hut'`) for all variables -- in this case, we're using the shortcut `UNCHANGED` syntax to declare the variables that don't change for this state. Without that, we'd be declaring that it's totally valid for Santa to deliver toys and for all elves to immediately disappear, or for the number of elves in the study to go from 0 to -50, neither of which are valid states in this problem.

Now let's describe Santa's other possible move, helping elves:

```tla
InviteElves ==
    /\ santa = "sleeping"
    /\ hut < 9
    /\ stuck = 3
    /\ santa' = "consulting"
    /\ study' = stuck
    /\ stuck' = 0
    /\ UNCHANGED <<hut, sleigh>>
```

Note how, although we don't change the value of `hut` in this definition, we still require it to be less than 9 -- according to this definition, it is _not valid_ for Santa to go from sleeping to consulting if there are 9 reindeer in the warming hut (since delivering toys takes priority).

Let's finish up Santa with a definition of how he gets back to sleep.

```tla
BackToSleep ==
    /\ santa /= "sleeping"
    /\ santa' = "sleeping"
    /\ sleigh' = 0          \* reindeer back on vacation
    /\ study' = 0           \* elves are back to work
    /\ UNCHANGED <<hut, stuck>>
```

Next, we'll create a step for reindeer returning from vacation.

```tla
ReindeerReturns ==
    /\ hut + sleigh < 9   \* a reindeer is still on vacation
    /\ hut' = hut + 1
    /\ UNCHANGED <<santa, sleigh, stuck, study>>
```

And a step for elves getting stuck.

```tla
ElfGetsStuck ==
    /\ stuck + study < 10   \* an elf is working
    /\ stuck < 3            \* room in line
    /\ stuck' = stuck + 1
    /\ UNCHANGED <<santa, hut, sleigh, study>>
```

Note that this definition is very Santa-focused, in that it only tracks elves waiting to enter the study in groups of 3, and assumes that extra elves beyond 3 will just keep working.

Finally, we'll declare some formulas that will be useful when checking our spec for validity -- we'll set these up shortly as _invariants_ (things that must always be true).

```tla
SleighOK ==
    santa = "delivering" => sleigh = 9

StudyOK ==
    santa = "consulting" => study = 3
```

(Here we use the "implies" operator `=>` -- in other words, "if Santa is delivering toys, there must be 9 reindeer attached to the sleigh", and, "if Santa is consulting, there must be 3 elves in the study".)

Last, we describe where everything starts, and what counts as a valid step:

```tla
Init ==
    /\ santa = "sleeping"
    /\ hut = 0
    /\ sleigh = 0
    /\ stuck = 0
    /\ study = 0

Next ==
    \/ DeliverToys
    \/ InviteElves
    \/ BackToSleep
    \/ ReindeerReturns
    \/ ElfGetsStuck

Spec == Init /\ [][Next]_<<santa, hut, sleigh, stuck, study>>
```

In TLA+, your main definition typically looks like the boilerplate above: define the starting state(s), define the list of possible state transitions, and then declare the valid behaviors of the system. (The \/ operator means "or", so Next is "any one of these steps".) The Spec syntax is a bit funny, but the way it reads is: a run of our system is valid if its first state satisfies Init, and every step after that is either a Next step, or a step where nothing in <<santa, hut, sleigh, stuck, study>> changes at all.

When we run TLC on our spec to check it, we provide a small configuration file; here's ours:

```tla-cfg
SPECIFICATION Spec
INVARIANTS SleighOK StudyOK
```

TLC explores every state of our state machine in under a second:

```text
Model checking completed. No error has been found.
193 states generated, 84 distinct states found, 0 states left on queue.
```

Success! Sort of.

We've shown that it's possible to model the Santa Claus problem, declare the valid things that can happen, and represent it as a state machine. But this isn't really a model of Trono's (or anyone else's) _solution_ to the problem -- the specifics of how elves and reindeer keep track of themselves, when Santa gets woken up, and so on, is all very abstract.

In concurrency terms, we would say that our model is _coarse-grained_ (Leslie Lamport, the creator of TLA+, calls this the _grain of atomicity_). Single steps like `DeliverToys` are atomically performing many actions, such as Santa waking up, warming hut emptying out, and nine reindeer magically appearing in their harnesses. When a model is coarse, it is shorter and has fewer states, but also hides potential bugs, because it is far removed from actual implementation.

In contrast, a _fine-grained_ model splits each operation down into many smaller sub-operations; this makes it possible to find bugs that involve various interleavings of state, but also significantly increases the total number of states in the state machine.

In this case, to check Ben-Ari's assertion, we're going to need to make our model much finer grained -- fine-grained enough to accurately represent Trono's original pseudocode algorithm. In this algorithm, Trono relies on semaphores to control behavior, and a semaphore only guarantees one thing: each individual `P` (wait) and `V` (signal) is atomic. Everything in between -- including the moment right after a `V`, when a released thread hasn't run yet -- is fair game for other threads to interleave. To check if Trono's solution is right, we need to model it at the semaphore level.

## One step at a time

Let's look at Trono's solution, focusing on the reindeer half first. Here's the reindeer's loop:

```c
for (;;) {
  // tan on the beaches in the Pacific until Christmas is close
  P(rmutex)
    rein_ct++
    if (rein_ct == REINDEER) {
      V(rmutex)
      V(santa)
    }
    else {
      V(rmutex)
      P(rein_wait)
    }
  /* all reindeer waiting to be attached to the sleigh */
  P(sleigh)
  // fly off to deliver the toys
  P(done)
  // head back to the Pacific islands
}
```

And here's Santa's half:

```c
for (;;) {
  P(santa)  /* Santa "rests" */
  if (rein_ct == REINDEER) {
    rein_ct = 0
    for (i = 0; i < REINDEER - 1; i++)
      V(rein_wait)
    for (i = 0; i < REINDEER; i++)
      V(sleigh)
    // deliver all the toys and return
    for (i = 0; i < REINDEER; i++)
      V(done)
  }
  else { /* 3 elves have arrived */
    // We'll come back to "helping the elves" later...
  }
}
```

Each returning reindeer bumps a shared counter, `rein_ct`. The first eight wait on the `rein_wait` semaphore (that's the warming hut), and the ninth wakes Santa up. Santa releases the other eight, signals `sleigh` nine times (one per reindeer), delivers the toys, and signals `done` nine times to send everyone back to the beach.

When we model a program like this in TLA+, we often use a variable called `pc` (program counter), which is another _piece of state_ in the state machine. For example, imagine if you had a C program, and on line 5, we have the statement `i = 10;`. To model this in TLA+, you would write:

```tla
    /\ pc = 5
    /\ pc' = 6
    /\ i' = 10
```

In our problem, we don't have just one program counter: we have Santa's position in his algorithm, each of the reindeer's positions in the reindeer's algorithm, and so on. Luckily, TLA+ gives us easy ways to model all this.

```tla
VARIABLES
    santa,     \* Santa's position in his code
    r,         \* r[p] = number of reindeer at position p in code
    e,         \* e[p] = number of elves at position p in code
    sem,       \* sem[s] = value of semaphore s
    reinCt,    \* rein_ct in Trono's algorithm
    elfCt,     \* elf_ct in Trono's algorithm
    answered   \* how many elves Santa has answered
```

We will use variables `r`, `e` and `sem` like dictionaries -- e.g. `r["hut"]` can represent the number of reindeer sitting at the line `P(rein_wait)`, `r["harness"]` can represent the number of reindeer sitting at the line `P(sleigh)`, and so on.  To make the rest of our definitions easier, let's create a helper (in TLA+, an _operator_ -- basically a reusable definition with parameters) for moving reindeer and elves from one point in the code to the next:

```tla
Move(c, from, to) == [c EXCEPT ![from] = @ - 1, ![to] = @ + 1]
```

You can read this as: "return a new copy of the dictionary `c`, except that the value in position `from` should be decremented by 1 and the value in position `to` should be incremented by 1".

It would also be nice if we can easily model what Trono's `P()` and `V()` calls are supposed to do:

```tla
P(s)    == /\ sem[s] > 0
           /\ sem' = [sem EXCEPT ![s] = @ - 1]

V(s, n) == sem' = [sem EXCEPT ![s] = @ + n]
```

Again, we use the "except" keyword to return a copy of the semaphore dictionary with one entry modified. The `P` transition is only allowed if the semaphore's value is _more than 0_, and subtracts 1; the `V` transition always works and adds `n` to the value of the semaphore.

With that out of the way, we can model the first interesting step in the reindeer's logic: return home, and either wake Santa or head to the warming hut. (There's an even earlier step, `R_tan`, which just moves a reindeer from `"tan"` on the beach to `"back"` at the North Pole.)

```tla
R_back ==
    /\ r["back"] > 0
    /\ reinCt' = reinCt + 1
    /\ IF reinCt + 1 = 9
         THEN /\ V("santa", 1)                   \* last one wakes Santa
              /\ r' = Move(r, "back", "harness")
         ELSE /\ r' = Move(r, "back", "hut")     \* wait in the warming hut
              /\ UNCHANGED sem
    /\ UNCHANGED << santa, e, elfCt, answered >>
```

(Note the line `UNCHANGED sem` -- remember that `P` and `V` are helper wrappers for _changes to the state of semaphores_. Every state transition must indicate the next state for each variable, so if we _aren't_ waking Santa, this line requires that nothing about the santa semaphore or any other semaphore changed during this transition.)

> One simplification worth calling out: Trono's `P(rmutex)` ... `V(rmutex)` exists only to make the counter update safe, so I've folded the whole thing -- including the last reindeer's `V(santa)` -- into a single step. Everything else gets one step per semaphore operation.

Next, we have Trono's `P(sleigh)` line: if at least one reindeer is at this line, and the semaphore is positive, one of them can get harnessed and ready to fly.

```tla
R_harness ==
    /\ r["harness"] > 0
    /\ P("sleigh")
    /\ r' = Move(r, "harness", "fly")
    /\ UNCHANGED << santa, e, elfCt, reinCt, answered >>
```

Now we give Santa's side the same treatment. Releasing the reindeer, harnessing them, and delivering toys are now three separate steps instead of one.

```tla
S_check ==
    /\ santa = "check"
    /\ IF reinCt = 9
         THEN /\ reinCt' = 0
              /\ V("reinWait", 9 - 1)
              /\ santa' = "harness"
         ELSE ...
              \* the elves' half (we'll fill in later)

S_harness ==
    /\ santa = "harness"
    /\ V("sleigh", 9)
    /\ santa' = "deliver"
    /\ UNCHANGED << ... >>

S_deliver ==
    /\ santa = "deliver"
    /\ santa' = "delivering"
    /\ UNCHANGED << ... >>
```

That's the interesting part. The remaining steps (`R_tan`, `R_hut`, `R_fly`, `R_landed`, `S_sleep` and `S_return`) follow the same pattern, along with an `Init` and a `Next` that tie them all together.

Now let's update our previous definition of our invariant, `SleighOK`. This is essentially the same as before, but more fine-grained: if Santa is delivering, all reindeer must be past the `P(sleigh)` line. In our model, that's reindeer at `"fly"` (harnessed and flying) plus reindeer at `"landed"` (back home, waiting at `P(done)` to be unharnessed).

```tla
Sleigh == r["fly"] + r["landed"]

SleighOK ==
    santa = "delivering" => Sleigh = 9
```

Running TLC on this spec almost immediately finds a problem.

```text
Error: Invariant SleighOK is violated.
Error: The behavior up to this point is:
State 1: <Initial predicate>
/\ santa = "sleeping"
/\ reinCt = 0
/\ r = [tan |-> 9, back |-> 0, hut |-> 0, harness |-> 0, fly |-> 0, landed |-> 0]
/\ sem = [santa |-> 0, reinWait |-> 0, sleigh |-> 0, done |-> 0, ...]

... (truncated for length) ...

State 23: <S_deliver line 195, col 5 to line 197, col 55 of module SantaTrono>
/\ santa = "delivering"
/\ reinCt = 0
/\ r = [tan |-> 0, back |-> 0, hut |-> 8, harness |-> 1, fly |-> 0, landed |-> 0]
/\ sem = [santa |-> 0, reinWait |-> 8, sleigh |-> 9, done |-> 0, ...]

8446 states generated, 2749 distinct states found, 563 states left on queue.
```

TLC's error trace includes the full sequence of steps that brought us to the point when our invariant was violated. Interpreting a bit:

| Steps | What happens |
|---|---|
| 1-18 | All nine reindeer return from vacation. The first eight wait in the hut; the ninth wakes Santa. |
| 19 | Santa wakes up. |
| 20 | Santa sees all the reindeer are back, and releases the eight in the hut. |
| 21 | Santa signals `sleigh` nine times. |
| 22 | Santa delivers toys. |

Now look at the last state reported. Santa is `"delivering"`, but `fly` and `landed` are both 0 -- there are **zero** reindeer on the sleigh. Eight are still sitting in the hut, and the ninth is still standing in front of `P(sleigh)`. Santa released everybody, but nobody has actually _gone_ anywhere yet.

We've reproduced the exact issue that Ben-Ari described: the reindeer processes are unblocked, but nothing guarantees they have actually done anything by the time Santa attempts to deliver his toys.

### The elves

In Trono's solution, he uses a counting semaphore called `only_elves` that starts at 3: only 3 elves can request help from Santa at the same time, and everyone else waits their turn.

```c
for (;;) {
  P(only_elves)  /* only 3 elves "in" */
  P(emutex)
    elf_ct++
    if (elf_ct == ELVES) {
      V(emutex)
      V(santa)  /* 3rd elf wakes Santa */
    }
    else {
      V(emutex)
      P(santa_signal)  /* wait outside Santa's shop door */
    }
  P(problem)
  // ask question
  P(elf_done)
  V(only_elves)
}
```

And here's the Santa half we ignored earlier:

```c
  else { /* 3 elves have arrived */
    for (i = 0; i < ELVES - 1; i++)
      V(santa_signal)
    P(emutex)
      elf_ct = 0
    V(emutex)
    for (i = 0; i < ELVES; i++) {
      V(problem)
      // answer that question
      V(elf_done)
    }
  }
```

So here, Santa doesn't consult with all three elves at once. He hears out one problem at a time, answers it, and then sends that elf on their way. This will require a new rule for the elves: if Santa is _answering_ a question, some elf must have actually asked one (in other words, the number of elves waiting at `P(elf_done)` must be more than the number of signals waiting in the `elf_done` semaphore).

```tla
QuestionOK ==
    santa = "answering" => e["asked"] > sem["elfDone"]
```

TLC finds a problem here too, in just 12 steps: three elves get in line, two wait outside, and the third wakes Santa. Santa signals the two outside, resets the count, signals `problem`, and starts answering. But none of the three elves has moved: the two outside have been released but haven't run, and the third is still sitting at `P(problem)`. Santa is answering a question, but nobody has asked yet.

## Checking Trono's assumption

We've shown that our TLA+ model of Trono's solution does indeed have an issue. An interesting question is: if it _was_ true that a released thread immediately ran, and kept running until it was blocked again, is the solution correct? (After all, some scheduling systems do work this way.)

In TLA+, we can actually ask this question, by modifying our definition of `Next`, forcing Santa's next action to wait if any pending reindeer or elf actions exist.

```tla
Released ==
    \/ r["hut"] > 0     /\ sem["reinWait"] > 0
    \/ r["harness"] > 0 /\ sem["sleigh"] > 0
    \/ ...

Next == (Santa /\ ~Released) \/ Reindeer \/ Elves
```

With this new rule added, TLC runs, checks all 14,078 possible states and finds zero errors. Nice to know! Other than the issue Ben-Ari raised, the original solution checks out.

## The fix

In a footnote, Ben-Ari mentions that Trono himself said the solution could be fixed "with another pair of semaphores". Here's one version of that: every time Santa releases someone, he waits for them to check in before moving on.

The first new semaphore, `harnessed`, is for the reindeer. Each reindeer signals it once it's on the sleigh:

```tla
R_fly ==
    /\ r["fly"] > 0
    /\ V("harnessed", 1)                      \* "I'm harnessed!"
    /\ r' = Move(r, "fly", "landed")
    /\ UNCHANGED << ... >>
```

And Santa gets a new step after `V(sleigh)`, which waits for all nine check-ins before he takes off. (The `S_harness` now hands off to this step instead of going straight to `deliver`.)

```tla
S_countHarnessed ==
    /\ santa = "countHarnessed"
    /\ sem["harnessed"] >= 9
    /\ sem' = [sem EXCEPT !["harnessed"] = @ - 9]
    /\ santa' = "deliver"
    /\ UNCHANGED << ... >>
```

We then add a similar semaphore for the elves, `asked`. Each elf signals `asked` once it has asked its question, and after each `V(problem)`, Santa waits on `P(asked)` before he answers.

With these new semaphores added, TLC checks all 68,253 states and finds zero errors, this time with no built-in scheduling assumptions.

## "Exhaustively testable pseudo-code"

So what's the deal with TLA+?

Back in 2015, a group of AWS engineers published [How Amazon Web Services Uses Formal Methods](https://doi.org/10.1145/2699417), describing how they'd been using TLA+ on systems like S3 and DynamoDB. In DynamoDB, the model checker found a data-loss bug whose shortest reproduction was 35 high-level steps long -- a bug that had already made it through design reviews, code reviews, and testing. Nobody is going to stumble onto a 35-step interleaving by running the tests a few more times.

To get people onboard internally, they avoided phrasing things as "formal proofs", because those were widely considered impractical. Instead, they called TLA+ **exhaustively testable pseudo-code**, and found that they could get engineers familiar enough with TLA+ to get useful results in under three weeks. That's impressive, although probably not impressive enough to run off and learn yourself unless your company is actively pushing it.

But with AI, that is changing -- there's newfound interest in formal proofs now that AI can do a lot of the heavy lifting. Last week, Anthropic released [Rattle](https://thenewstack.io/anthropic-rattle-verified-language/), a research-preview programming language (borrowing heavily from Rust) for writing code along with machine-checked proofs.

Rattle and TLA+ aren't really competitors, in that TLA+ is intended to reason about _system design_ divorced from implementation, whereas Rattle is intended to reason about the particular implementation. But the reasoning makes sense: if AI is going to write more of our code, rather than relying completely on unit tests, maybe we should ask it to write formal proofs and then check them as well.

## Next steps

If you'd like to learn more about TLA+, start at Lamport's [TLA+ home page](https://lamport.azurewebsites.net/tla/tla.html), and I heartily recommend his [TLA+ Video Course](https://www.youtube.com/@tlavideocourse8540). And, if you like this problem, also check out Allen Downey's free [Little Book of Semaphores](https://greenteapress.com/semaphores/), which includes it and similar problems.
