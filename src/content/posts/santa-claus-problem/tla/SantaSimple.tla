---------------------------- MODULE SantaSimple ----------------------------
\* The "population level" model from the post: Santa's state, plus how many
\* reindeer and elves are in each place. Every step is one big atomic jump.
EXTENDS Naturals

VARIABLES santa,   \* "sleeping"|"consulting"|"delivering"
          hut,     \* number of reindeer in warming hut
          sleigh,  \* number of reindeer harnessed to the sleigh
          stuck,   \* number of elves waiting to see Santa
          study    \* number of elves in Santa's study

vars == <<santa, hut, sleigh, stuck, study>>

Init ==
    /\ santa = "sleeping"
    /\ hut = 0
    /\ sleigh = 0
    /\ stuck = 0
    /\ study = 0

\* --- Santa ---------------------------------------------------------------

DeliverToys ==
    /\ santa = "sleeping"
    /\ hut = 9
    /\ santa' = "delivering"
    /\ hut' = 0
    /\ sleigh' = 9
    /\ UNCHANGED <<stuck, study>>

InviteElves ==
    /\ santa = "sleeping"
    /\ hut < 9
    /\ stuck = 3
    /\ santa' = "consulting"
    /\ study' = stuck
    /\ stuck' = 0
    /\ UNCHANGED <<hut, sleigh>>

BackToSleep ==
    /\ santa /= "sleeping"
    /\ santa' = "sleeping"
    /\ sleigh' = 0        \* reindeer head back to the South Pacific
    /\ study' = 0         \* elves head back to work
    /\ UNCHANGED <<hut, stuck>>

\* --- Reindeer and elves -------------------------------------------------

ReindeerReturns ==
    /\ hut + sleigh < 9   \* someone is still on vacation
    /\ hut' = hut + 1
    /\ UNCHANGED <<santa, sleigh, stuck, study>>

ElfGetsStuck ==
    /\ stuck + study < 10 \* someone is still working
    /\ stuck < 3          \* room in line
    /\ stuck' = stuck + 1
    /\ UNCHANGED <<santa, hut, sleigh, study>>

Next ==
    \/ DeliverToys
    \/ InviteElves
    \/ BackToSleep
    \/ ReindeerReturns
    \/ ElfGetsStuck

Spec == Init /\ [][Next]_vars

\* --- Rules that should always be true -----------------------------------

SleighOK ==
    santa = "delivering" => sleigh = 9

StudyOK ==
    santa = "consulting" => study = 3
=============================================================================
