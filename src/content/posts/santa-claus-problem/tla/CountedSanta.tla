---------------------------- MODULE CountedSanta ----------------------------
\* Trono's semaphore solution (Fixed = FALSE) and the head-count fix (Fixed = TRUE),
\* modeled one semaphore operation at a time. Reindeer and elves are anonymous:
\* instead of tracking where each one is, we track HOW MANY are at each point in
\* the code. (Same algorithm as the earlier PlusCal TronoSanta / FixedSanta.)
EXTENDS Naturals

CONSTANTS NumReindeer, NumElves, GroupSize,
          Fixed     \* FALSE = Trono's solution, TRUE = with head counts

VARIABLES
    santa,                        \* Santa's position in his code
    r,                            \* r[p] = number of reindeer at position p
    e,                            \* e[p] = number of elves at position p
    santaSem, reindeerWait, harness, unharness,
    elfLock, elfWait, inviteIn, showOut,
    reindeerDone, elfDone,
    reindeerCount, elfCount

vars == <<santa, r, e, santaSem, reindeerWait, harness, unharness,
          elfLock, elfWait, inviteIn, showOut, reindeerDone, elfDone,
          reindeerCount, elfCount>>

RPos == {"vacation", "return", "hut", "harness", "sleigh", "unharness", "leave"}
EPos == {"work", "lock", "count", "stuck", "in", "study", "out", "leave"}

\* Move one reindeer (or elf) from one position to another.
Move(c, from, to) == [c EXCEPT ![from] = @ - 1, ![to] = @ + 1]

Init ==
    /\ santa = "sleeping"
    /\ r = [p \in RPos |-> IF p = "vacation" THEN NumReindeer ELSE 0]
    /\ e = [p \in EPos |-> IF p = "work" THEN NumElves ELSE 0]
    /\ santaSem = 0 /\ reindeerWait = 0 /\ harness = 0 /\ unharness = 0
    /\ elfLock = 1 /\ elfWait = 0 /\ inviteIn = 0 /\ showOut = 0
    /\ reindeerDone = 0 /\ elfDone = 0
    /\ reindeerCount = 0 /\ elfCount = 0

---------------------------------------------------------------------------
\* Santa

S_sleep == /\ santa = "sleeping" /\ santaSem > 0
           /\ santaSem' = santaSem - 1 /\ santa' = "check"
           /\ UNCHANGED <<r, e, reindeerWait, harness, unharness, elfLock, elfWait,
                          inviteIn, showOut, reindeerDone, elfDone, reindeerCount,
                          elfCount>>

S_check == /\ santa = "check"
           /\ IF reindeerCount = NumReindeer
                THEN /\ reindeerCount' = 0
                     /\ reindeerWait' = reindeerWait + (NumReindeer - 1)
                     /\ santa' = "harness"
                     /\ UNCHANGED elfWait
                ELSE /\ elfWait' = elfWait + (GroupSize - 1)
                     /\ santa' = "invite"
                     /\ UNCHANGED <<reindeerCount, reindeerWait>>
           /\ UNCHANGED <<r, e, santaSem, harness, unharness, elfLock, inviteIn,
                          showOut, reindeerDone, elfDone, elfCount>>

S_harness == /\ santa = "harness"
             /\ harness' = harness + NumReindeer
             /\ santa' = IF Fixed THEN "countHarnessed" ELSE "deliver"
             /\ UNCHANGED <<r, e, santaSem, reindeerWait, unharness, elfLock, elfWait,
                            inviteIn, showOut, reindeerDone, elfDone, reindeerCount,
                            elfCount>>

S_countHarnessed == /\ santa = "countHarnessed" /\ reindeerDone >= NumReindeer
                    /\ reindeerDone' = reindeerDone - NumReindeer
                    /\ santa' = "deliver"
                    /\ UNCHANGED <<r, e, santaSem, reindeerWait, harness, unharness,
                                   elfLock, elfWait, inviteIn, showOut, elfDone,
                                   reindeerCount, elfCount>>

S_deliver == /\ santa = "deliver"
             /\ santa' = "delivering"
             /\ UNCHANGED <<r, e, santaSem, reindeerWait, harness, unharness, elfLock,
                            elfWait, inviteIn, showOut, reindeerDone, elfDone,
                            reindeerCount, elfCount>>

S_unharness == /\ santa = "delivering"
               /\ unharness' = unharness + NumReindeer
               /\ santa' = IF Fixed THEN "countUnharnessed" ELSE "sleeping"
               /\ UNCHANGED <<r, e, santaSem, reindeerWait, harness, elfLock, elfWait,
                              inviteIn, showOut, reindeerDone, elfDone, reindeerCount,
                              elfCount>>

S_countUnharnessed == /\ santa = "countUnharnessed" /\ reindeerDone >= NumReindeer
                      /\ reindeerDone' = reindeerDone - NumReindeer
                      /\ santa' = "sleeping"
                      /\ UNCHANGED <<r, e, santaSem, reindeerWait, harness, unharness,
                                     elfLock, elfWait, inviteIn, showOut, elfDone,
                                     reindeerCount, elfCount>>

S_invite == /\ santa = "invite"
            /\ inviteIn' = inviteIn + GroupSize
            /\ santa' = IF Fixed THEN "countIn" ELSE "consult"
            /\ UNCHANGED <<r, e, santaSem, reindeerWait, harness, unharness, elfLock,
                           elfWait, showOut, reindeerDone, elfDone, reindeerCount,
                           elfCount>>

S_countIn == /\ santa = "countIn" /\ elfDone >= GroupSize
             /\ elfDone' = elfDone - GroupSize
             /\ santa' = "consult"
             /\ UNCHANGED <<r, e, santaSem, reindeerWait, harness, unharness, elfLock,
                            elfWait, inviteIn, showOut, reindeerDone, reindeerCount,
                            elfCount>>

S_consult == /\ santa = "consult"
             /\ santa' = "consulting"
             /\ UNCHANGED <<r, e, santaSem, reindeerWait, harness, unharness, elfLock,
                            elfWait, inviteIn, showOut, reindeerDone, elfDone,
                            reindeerCount, elfCount>>

\* In Trono's version, showing the elves out also resets the count and
\* releases the elf lock. In the fixed version, that waits for the head count.
S_showOut == /\ santa = "consulting"
             /\ showOut' = showOut + GroupSize
             /\ IF Fixed
                  THEN /\ santa' = "countOut"
                       /\ UNCHANGED <<elfCount, elfLock>>
                  ELSE /\ santa' = "sleeping"
                       /\ elfCount' = 0
                       /\ elfLock' = elfLock + 1
             /\ UNCHANGED <<r, e, santaSem, reindeerWait, harness, unharness, elfWait,
                            inviteIn, reindeerDone, elfDone, reindeerCount>>

S_countOut == /\ santa = "countOut" /\ elfDone >= GroupSize
              /\ elfDone' = elfDone - GroupSize
              /\ elfCount' = 0
              /\ elfLock' = elfLock + 1
              /\ santa' = "sleeping"
              /\ UNCHANGED <<r, e, santaSem, reindeerWait, harness, unharness, elfWait,
                             inviteIn, showOut, reindeerDone, reindeerCount>>

Santa == S_sleep \/ S_check \/ S_harness \/ S_countHarnessed \/ S_deliver
         \/ S_unharness \/ S_countUnharnessed \/ S_invite \/ S_countIn
         \/ S_consult \/ S_showOut \/ S_countOut

---------------------------------------------------------------------------
\* Reindeer: "some reindeer at position p takes its next step"

R_vacation == /\ r["vacation"] > 0
              /\ r' = Move(r, "vacation", "return")
              /\ UNCHANGED <<santa, e, santaSem, reindeerWait, harness, unharness,
                             elfLock, elfWait, inviteIn, showOut, reindeerDone, elfDone,
                             reindeerCount, elfCount>>

R_return == /\ r["return"] > 0
            /\ reindeerCount' = reindeerCount + 1
            /\ IF reindeerCount + 1 = NumReindeer
                 THEN /\ santaSem' = santaSem + 1          \* last one wakes Santa
                      /\ r' = Move(r, "return", "harness")
                 ELSE /\ r' = Move(r, "return", "hut")     \* wait in the hut
                      /\ UNCHANGED santaSem
            /\ UNCHANGED <<santa, e, reindeerWait, harness, unharness, elfLock, elfWait,
                           inviteIn, showOut, reindeerDone, elfDone, elfCount>>

R_wait == /\ r["hut"] > 0 /\ reindeerWait > 0
          /\ reindeerWait' = reindeerWait - 1
          /\ r' = Move(r, "hut", "harness")
          /\ UNCHANGED <<santa, e, santaSem, harness, unharness, elfLock, elfWait,
                         inviteIn, showOut, reindeerDone, elfDone, reindeerCount,
                         elfCount>>

R_harness == /\ r["harness"] > 0 /\ harness > 0
             /\ harness' = harness - 1
             /\ r' = Move(r, "harness", "sleigh")
             /\ UNCHANGED <<santa, e, santaSem, reindeerWait, unharness, elfLock,
                            elfWait, inviteIn, showOut, reindeerDone, elfDone,
                            reindeerCount, elfCount>>

R_deliver == /\ r["sleigh"] > 0
             /\ reindeerDone' = IF Fixed THEN reindeerDone + 1 ELSE reindeerDone
             /\ r' = Move(r, "sleigh", "unharness")
             /\ UNCHANGED <<santa, e, santaSem, reindeerWait, harness, unharness,
                            elfLock, elfWait, inviteIn, showOut, elfDone,
                            reindeerCount, elfCount>>

R_unharness == /\ r["unharness"] > 0 /\ unharness > 0
               /\ unharness' = unharness - 1
               /\ r' = Move(r, "unharness", IF Fixed THEN "leave" ELSE "vacation")
               /\ UNCHANGED <<santa, e, santaSem, reindeerWait, harness, elfLock,
                              elfWait, inviteIn, showOut, reindeerDone, elfDone,
                              reindeerCount, elfCount>>

R_leave == /\ r["leave"] > 0
           /\ reindeerDone' = reindeerDone + 1
           /\ r' = Move(r, "leave", "vacation")
           /\ UNCHANGED <<santa, e, santaSem, reindeerWait, harness, unharness,
                          elfLock, elfWait, inviteIn, showOut, elfDone,
                          reindeerCount, elfCount>>

Reindeer == R_vacation \/ R_return \/ R_wait \/ R_harness \/ R_deliver
            \/ R_unharness \/ R_leave

---------------------------------------------------------------------------
\* Elves

E_work == /\ e["work"] > 0
          /\ e' = Move(e, "work", "lock")
          /\ UNCHANGED <<santa, r, santaSem, reindeerWait, harness, unharness,
                         elfLock, elfWait, inviteIn, showOut, reindeerDone, elfDone,
                         reindeerCount, elfCount>>

E_lock == /\ e["lock"] > 0 /\ elfLock > 0
          /\ elfLock' = elfLock - 1
          /\ e' = Move(e, "lock", "count")
          /\ UNCHANGED <<santa, r, santaSem, reindeerWait, harness, unharness,
                         elfWait, inviteIn, showOut, reindeerDone, elfDone,
                         reindeerCount, elfCount>>

E_count == /\ e["count"] > 0
           /\ elfCount' = elfCount + 1
           /\ IF elfCount + 1 = GroupSize
                THEN /\ santaSem' = santaSem + 1       \* wake Santa, keep the lock
                     /\ e' = Move(e, "count", "in")
                     /\ UNCHANGED elfLock
                ELSE /\ elfLock' = elfLock + 1
                     /\ e' = Move(e, "count", "stuck")
                     /\ UNCHANGED santaSem
           /\ UNCHANGED <<santa, r, reindeerWait, harness, unharness, elfWait,
                          inviteIn, showOut, reindeerDone, elfDone, reindeerCount>>

E_wait == /\ e["stuck"] > 0 /\ elfWait > 0
          /\ elfWait' = elfWait - 1
          /\ e' = Move(e, "stuck", "in")
          /\ UNCHANGED <<santa, r, santaSem, reindeerWait, harness, unharness,
                         elfLock, inviteIn, showOut, reindeerDone, elfDone,
                         reindeerCount, elfCount>>

E_in == /\ e["in"] > 0 /\ inviteIn > 0
        /\ inviteIn' = inviteIn - 1
        /\ e' = Move(e, "in", "study")
        /\ UNCHANGED <<santa, r, santaSem, reindeerWait, harness, unharness,
                       elfLock, elfWait, showOut, reindeerDone, elfDone,
                       reindeerCount, elfCount>>

E_consult == /\ e["study"] > 0
             /\ elfDone' = IF Fixed THEN elfDone + 1 ELSE elfDone
             /\ e' = Move(e, "study", "out")
             /\ UNCHANGED <<santa, r, santaSem, reindeerWait, harness, unharness,
                            elfLock, elfWait, inviteIn, showOut, reindeerDone,
                            reindeerCount, elfCount>>

E_out == /\ e["out"] > 0 /\ showOut > 0
         /\ showOut' = showOut - 1
         /\ e' = Move(e, "out", IF Fixed THEN "leave" ELSE "work")
         /\ UNCHANGED <<santa, r, santaSem, reindeerWait, harness, unharness,
                        elfLock, elfWait, inviteIn, reindeerDone, elfDone,
                        reindeerCount, elfCount>>

E_leave == /\ e["leave"] > 0
           /\ elfDone' = elfDone + 1
           /\ e' = Move(e, "leave", "work")
           /\ UNCHANGED <<santa, r, santaSem, reindeerWait, harness, unharness,
                          elfLock, elfWait, inviteIn, showOut, reindeerDone,
                          reindeerCount, elfCount>>

Elves == E_work \/ E_lock \/ E_count \/ E_wait \/ E_in \/ E_consult
         \/ E_out \/ E_leave

---------------------------------------------------------------------------
Next == Santa \/ Reindeer \/ Elves
Spec == Init /\ [][Next]_vars

\* Reindeer past P(harness), and elves past P(inviteIn)
Sleigh == r["sleigh"] + r["unharness"]
Study  == e["study"] + e["out"]

SleighReady == santa = "delivering" => Sleigh = NumReindeer
StudyReady  == santa = "consulting" => Study = GroupSize

---------------------------------------------------------------------------
\* Trono's assumption: a reindeer or elf released from a semaphore runs right
\* away, before Santa gets to take another step.
Released ==
    \/ r["hut"] > 0       /\ reindeerWait > 0
    \/ r["harness"] > 0   /\ harness > 0
    \/ r["sleigh"] > 0
    \/ r["unharness"] > 0 /\ unharness > 0
    \/ e["stuck"] > 0     /\ elfWait > 0
    \/ e["in"] > 0        /\ inviteIn > 0
    \/ e["study"] > 0
    \/ e["out"] > 0       /\ showOut > 0

NextImmediate == (Santa /\ ~Released) \/ Reindeer \/ Elves
SpecImmediate == Init /\ [][NextImmediate]_vars
=============================================================================
