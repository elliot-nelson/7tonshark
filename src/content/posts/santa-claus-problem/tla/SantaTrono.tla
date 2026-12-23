----------------------------- MODULE SantaTrono -----------------------------
\* John Trono's semaphore solution to the Santa Claus problem, transcribed from
\* the appendix of "A New Exercise in Concurrency" (SIGCSE Bulletin 26(3), 1994),
\* one semaphore operation per step.
\*
\* Reindeer and elves are anonymous: r[p] / e[p] is HOW MANY are at position p
\* in their code. Semaphores use Trono's names. Updates to rein_ct / elf_ct are
\* single steps (Trono protects them with rmutex / emutex).
\*
\* Fixed = TRUE adds "another pair of semaphores" (harnessed, asked) so Santa
\* waits for the reindeer / elf he released to actually show up.
EXTENDS Naturals

CONSTANTS NumReindeer, NumElves, GroupSize, Fixed

VARIABLES santa,   \* Santa's position in his code
          r,       \* r[p] = number of reindeer at position p
          e,       \* e[p] = number of elves at position p
          sem,     \* sem[s] = value of semaphore s
          reinCt,  \* rein_ct: number of reindeer back
          elfCt,   \* elf_ct: number of elves with a problem
          answered \* Santa's loop counter: elves answered so far

vars == <<santa, r, e, sem, reinCt, elfCt, answered>>

RPos == {"tan", "back", "hut", "harness", "fly", "landed"}
EPos == {"work", "count", "outside", "door", "ask", "asked", "leave"}
Sems == {"santa", "reinWait", "sleigh", "done",
         "onlyElves", "santaSignal", "problem", "elfDone",
         "harnessed", "asked"}   \* the last two are only used by the fix

\* Move one reindeer (or elf) from one position to the next.
Move(c, from, to) == [c EXCEPT ![from] = @ - 1, ![to] = @ + 1]

\* Semaphore operations
P(s)    == /\ sem[s] > 0
           /\ sem' = [sem EXCEPT ![s] = @ - 1]
V(s, n) == sem' = [sem EXCEPT ![s] = @ + n]

Init ==
    /\ santa = "sleeping"
    /\ r = [p \in RPos |-> IF p = "tan" THEN NumReindeer ELSE 0]
    /\ e = [p \in EPos |-> IF p = "work" THEN NumElves ELSE 0]
    /\ sem = [s \in Sems |-> IF s = "onlyElves" THEN GroupSize ELSE 0]
    /\ reinCt = 0
    /\ elfCt = 0
    /\ answered = 0

-----------------------------------------------------------------------------
\* Reindeer process

\*   tan on the beaches in the Pacific until Christmas is close
R_tan ==
    /\ r["tan"] > 0
    /\ r' = Move(r, "tan", "back")
    /\ UNCHANGED <<santa, e, sem, reinCt, elfCt, answered>>

\*   P(rmutex); rein_ct++; if last: V(santa) else P(rein_wait)
R_back ==
    /\ r["back"] > 0
    /\ reinCt' = reinCt + 1
    /\ IF reinCt + 1 = NumReindeer
         THEN /\ V("santa", 1)                     \* last one wakes Santa
              /\ r' = Move(r, "back", "harness")
         ELSE /\ r' = Move(r, "back", "hut")       \* wait in the warming hut
              /\ UNCHANGED sem
    /\ UNCHANGED <<santa, e, elfCt, answered>>

\*   P(rein_wait)
R_hut ==
    /\ r["hut"] > 0
    /\ P("reinWait")
    /\ r' = Move(r, "hut", "harness")
    /\ UNCHANGED <<santa, e, reinCt, elfCt, answered>>

\*   P(sleigh)
R_harness ==
    /\ r["harness"] > 0
    /\ P("sleigh")
    /\ r' = Move(r, "harness", "fly")
    /\ UNCHANGED <<santa, e, reinCt, elfCt, answered>>

\*   fly off to deliver the toys    (the fix: V(harnessed) -- "I'm here!")
R_fly ==
    /\ r["fly"] > 0
    /\ IF Fixed THEN V("harnessed", 1) ELSE UNCHANGED sem
    /\ r' = Move(r, "fly", "landed")
    /\ UNCHANGED <<santa, e, reinCt, elfCt, answered>>

\*   P(done); head back to the Pacific islands
R_landed ==
    /\ r["landed"] > 0
    /\ P("done")
    /\ r' = Move(r, "landed", "tan")
    /\ UNCHANGED <<santa, e, reinCt, elfCt, answered>>

Reindeer == R_tan \/ R_back \/ R_hut \/ R_harness \/ R_fly \/ R_landed

-----------------------------------------------------------------------------
\* Elf process

\*   (run into a problem) P(only_elves)
E_work ==
    /\ e["work"] > 0
    /\ P("onlyElves")
    /\ e' = Move(e, "work", "count")
    /\ UNCHANGED <<santa, r, reinCt, elfCt, answered>>

\*   P(emutex); elf_ct++; if third: V(santa) else P(santa_signal)
E_count ==
    /\ e["count"] > 0
    /\ elfCt' = elfCt + 1
    /\ IF elfCt + 1 = GroupSize
         THEN /\ V("santa", 1)                     \* third elf wakes Santa
              /\ e' = Move(e, "count", "door")
         ELSE /\ e' = Move(e, "count", "outside")  \* wait outside Santa's door
              /\ UNCHANGED sem
    /\ UNCHANGED <<santa, r, reinCt, answered>>

\*   P(santa_signal)
E_outside ==
    /\ e["outside"] > 0
    /\ P("santaSignal")
    /\ e' = Move(e, "outside", "door")
    /\ UNCHANGED <<santa, r, reinCt, elfCt, answered>>

\*   P(problem)
E_door ==
    /\ e["door"] > 0
    /\ P("problem")
    /\ e' = Move(e, "door", "ask")
    /\ UNCHANGED <<santa, r, reinCt, elfCt, answered>>

\*   ask question    (the fix: V(asked))
E_ask ==
    /\ e["ask"] > 0
    /\ IF Fixed THEN V("asked", 1) ELSE UNCHANGED sem
    /\ e' = Move(e, "ask", "asked")
    /\ UNCHANGED <<santa, r, reinCt, elfCt, answered>>

\*   P(elf_done)
E_asked ==
    /\ e["asked"] > 0
    /\ P("elfDone")
    /\ e' = Move(e, "asked", "leave")
    /\ UNCHANGED <<santa, r, reinCt, elfCt, answered>>

\*   V(only_elves)
E_leave ==
    /\ e["leave"] > 0
    /\ V("onlyElves", 1)
    /\ e' = Move(e, "leave", "work")
    /\ UNCHANGED <<santa, r, reinCt, elfCt, answered>>

Elves == E_work \/ E_count \/ E_outside \/ E_door \/ E_ask \/ E_asked \/ E_leave

-----------------------------------------------------------------------------
\* Santa process

\*   P(santa)
S_sleep ==
    /\ santa = "sleeping"
    /\ P("santa")
    /\ santa' = "check"
    /\ UNCHANGED <<r, e, reinCt, elfCt, answered>>

\*   if (rein_ct == REINDEER) { rein_ct = 0; V(rein_wait) x 8 } else elves
S_check ==
    /\ santa = "check"
    /\ IF reinCt = NumReindeer
         THEN /\ reinCt' = 0
              /\ V("reinWait", NumReindeer - 1)
              /\ santa' = "harness"
         ELSE /\ santa' = "signalElves"
              /\ UNCHANGED <<reinCt, sem>>
    /\ UNCHANGED <<r, e, elfCt, answered>>

\*   V(sleigh) x 9
S_harness ==
    /\ santa = "harness"
    /\ V("sleigh", NumReindeer)
    /\ santa' = IF Fixed THEN "countHarnessed" ELSE "deliver"
    /\ UNCHANGED <<r, e, reinCt, elfCt, answered>>

\*   (the fix) P(harnessed) x 9
S_countHarnessed ==
    /\ santa = "countHarnessed"
    /\ sem["harnessed"] >= NumReindeer
    /\ sem' = [sem EXCEPT !["harnessed"] = @ - NumReindeer]
    /\ santa' = "deliver"
    /\ UNCHANGED <<r, e, reinCt, elfCt, answered>>

\*   deliver all the toys and return
S_deliver ==
    /\ santa = "deliver"
    /\ santa' = "delivering"
    /\ UNCHANGED <<r, e, sem, reinCt, elfCt, answered>>

\*   V(done) x 9
S_return ==
    /\ santa = "delivering"
    /\ V("done", NumReindeer)
    /\ santa' = "sleeping"
    /\ UNCHANGED <<r, e, reinCt, elfCt, answered>>

\*   V(santa_signal) x 2
S_signalElves ==
    /\ santa = "signalElves"
    /\ V("santaSignal", GroupSize - 1)
    /\ santa' = "resetCount"
    /\ UNCHANGED <<r, e, reinCt, elfCt, answered>>

\*   P(emutex); elf_ct = 0; V(emutex)
S_resetCount ==
    /\ santa = "resetCount"
    /\ elfCt' = 0
    /\ answered' = 0
    /\ santa' = "callElf"
    /\ UNCHANGED <<r, e, sem, reinCt>>

\*   for each of the 3 elves: V(problem) ...
S_callElf ==
    /\ santa = "callElf"
    /\ V("problem", 1)
    /\ santa' = IF Fixed THEN "waitAsked" ELSE "answer"
    /\ UNCHANGED <<r, e, reinCt, elfCt, answered>>

\*   (the fix) P(asked)
S_waitAsked ==
    /\ santa = "waitAsked"
    /\ P("asked")
    /\ santa' = "answer"
    /\ UNCHANGED <<r, e, reinCt, elfCt, answered>>

\*   ... answer that question ...
S_answer ==
    /\ santa = "answer"
    /\ santa' = "answering"
    /\ UNCHANGED <<r, e, sem, reinCt, elfCt, answered>>

\*   ... V(elf_done)
S_answered ==
    /\ santa = "answering"
    /\ V("elfDone", 1)
    /\ answered' = answered + 1
    /\ santa' = IF answered + 1 = GroupSize THEN "sleeping" ELSE "callElf"
    /\ UNCHANGED <<r, e, reinCt, elfCt>>

Santa == S_sleep \/ S_check \/ S_harness \/ S_countHarnessed \/ S_deliver
         \/ S_return \/ S_signalElves \/ S_resetCount \/ S_callElf
         \/ S_waitAsked \/ S_answer \/ S_answered

-----------------------------------------------------------------------------
Next == Santa \/ Reindeer \/ Elves
Spec == Init /\ [][Next]_vars

\* Reindeer past P(sleigh), and not yet released by V(done)
Sleigh == r["fly"] + r["landed"]

\* If Santa is delivering toys, all nine reindeer are harnessed.
SleighOK == santa = "delivering" => Sleigh = NumReindeer

\* If Santa is answering a question, some elf has actually asked one
\* (and hasn't gotten an answer yet).
QuestionOK == santa = "answering" => e["asked"] > sem["elfDone"]

-----------------------------------------------------------------------------
\* Trono's assumption: a reindeer or elf released from a semaphore runs right
\* away (until it blocks again), before Santa gets to take another step.
Released ==
    \/ r["hut"] > 0     /\ sem["reinWait"] > 0
    \/ r["harness"] > 0 /\ sem["sleigh"] > 0
    \/ r["fly"] > 0
    \/ r["landed"] > 0  /\ sem["done"] > 0
    \/ e["outside"] > 0 /\ sem["santaSignal"] > 0
    \/ e["door"] > 0    /\ sem["problem"] > 0
    \/ e["ask"] > 0
    \/ e["asked"] > 0   /\ sem["elfDone"] > 0

NextImmediate == (Santa /\ ~Released) \/ Reindeer \/ Elves
SpecImmediate == Init /\ [][NextImmediate]_vars
=============================================================================
