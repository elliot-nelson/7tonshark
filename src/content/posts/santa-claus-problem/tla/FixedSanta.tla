----------------------------- MODULE FixedSanta -----------------------------
EXTENDS Naturals, FiniteSets, TLC

CONSTANTS Reindeer, Elves, GroupSize

NumReindeer == Cardinality(Reindeer)

(* --algorithm FixedSanta
variables
    santaSem = 0,                                 \* Santa sleeps here
    reindeerWait = 0, harness = 0, unharness = 0,
    elfLock = 1, elfWait = 0, inviteIn = 0, showOut = 0,
    reindeerDone = 0, elfDone = 0,                \* the head counts
    reindeerCount = 0, elfCount = 0,
    delivering = FALSE, consulting = FALSE;

define
    Harnessed == {r \in Reindeer : pc[r] \in {"R_deliver", "R_unharness"}}
    InOffice  == {e \in Elves : pc[e] \in {"E_consult", "E_out"}}

    SleighOK  == delivering => Harnessed = Reindeer
    OfficeOK  == consulting => Cardinality(InOffice) = GroupSize
end define;

macro P(s) begin await s > 0; s := s - 1; end macro;
macro V(s, n) begin s := s + n; end macro;
macro HeadCount(s, n) begin await s >= n; s := s - n; end macro;

fair process santa = "santa"
begin
S_sleep:
    while TRUE do
        P(santaSem);
S_check:
        if reindeerCount = NumReindeer then
            reindeerCount := 0;
            V(reindeerWait, NumReindeer - 1);    \* wake the 8 in the hut
S_harness:
            V(harness, NumReindeer);
S_countHarnessed:
            HeadCount(reindeerDone, NumReindeer);
S_deliver:
            delivering := TRUE;                  \* deliver toys
S_unharness:
            delivering := FALSE;
            V(unharness, NumReindeer);
S_countUnharnessed:
            HeadCount(reindeerDone, NumReindeer);
        else
            V(elfWait, GroupSize - 1);           \* wake the 2 waiting elves
S_invite:
            V(inviteIn, GroupSize);
S_countIn:
            HeadCount(elfDone, GroupSize);
S_consult:
            consulting := TRUE;                  \* consult on toy R&D
S_showOut:
            consulting := FALSE;
            V(showOut, GroupSize);
S_countOut:
            HeadCount(elfDone, GroupSize);
            elfCount := 0;
            V(elfLock, 1);
        end if;
    end while;
end process;

fair process reindeer \in Reindeer
begin
R_vacation:
    while TRUE do
R_return:
        reindeerCount := reindeerCount + 1;
        if reindeerCount = NumReindeer then
            V(santaSem, 1);                      \* last one wakes Santa
        else
R_wait:
            P(reindeerWait);                     \* wait in the hut
        end if;
R_harness:
        P(harness);
R_deliver:
        V(reindeerDone, 1);                      \* "I'm harnessed!"
R_unharness:
        P(unharness);
R_leave:
        V(reindeerDone, 1);                      \* "I'm unharnessed!"
    end while;
end process;

fair process elf \in Elves
begin
E_work:
    while TRUE do
E_lock:
        P(elfLock);
E_count:
        elfCount := elfCount + 1;
        if elfCount = GroupSize then
            V(santaSem, 1);                      \* third one wakes Santa,
                                                 \* and keeps the lock
        else
            V(elfLock, 1);
E_wait:
            P(elfWait);
        end if;
E_in:
        P(inviteIn);
E_consult:
        V(elfDone, 1);                           \* "I'm in!"
E_out:
        P(showOut);
E_leave:
        V(elfDone, 1);                           \* "I'm out!"
    end while;
end process;
end algorithm; *)
\* BEGIN TRANSLATION
VARIABLES pc, santaSem, reindeerWait, harness, unharness, elfLock, elfWait, 
          inviteIn, showOut, reindeerDone, elfDone, reindeerCount, elfCount, 
          delivering, consulting

(* define statement *)
Harnessed == {r \in Reindeer : pc[r] \in {"R_deliver", "R_unharness"}}
InOffice  == {e \in Elves : pc[e] \in {"E_consult", "E_out"}}

SleighOK  == delivering => Harnessed = Reindeer
OfficeOK  == consulting => Cardinality(InOffice) = GroupSize


vars == << pc, santaSem, reindeerWait, harness, unharness, elfLock, elfWait, 
           inviteIn, showOut, reindeerDone, elfDone, reindeerCount, elfCount, 
           delivering, consulting >>

ProcSet == {"santa"} \cup (Reindeer) \cup (Elves)

Init == (* Global variables *)
        /\ santaSem = 0
        /\ reindeerWait = 0
        /\ harness = 0
        /\ unharness = 0
        /\ elfLock = 1
        /\ elfWait = 0
        /\ inviteIn = 0
        /\ showOut = 0
        /\ reindeerDone = 0
        /\ elfDone = 0
        /\ reindeerCount = 0
        /\ elfCount = 0
        /\ delivering = FALSE
        /\ consulting = FALSE
        /\ pc = [self \in ProcSet |-> CASE self = "santa" -> "S_sleep"
                                        [] self \in Reindeer -> "R_vacation"
                                        [] self \in Elves -> "E_work"]

S_sleep == /\ pc["santa"] = "S_sleep"
           /\ santaSem > 0
           /\ santaSem' = santaSem - 1
           /\ pc' = [pc EXCEPT !["santa"] = "S_check"]
           /\ UNCHANGED << reindeerWait, harness, unharness, elfLock, elfWait, 
                           inviteIn, showOut, reindeerDone, elfDone, 
                           reindeerCount, elfCount, delivering, consulting >>

S_check == /\ pc["santa"] = "S_check"
           /\ IF reindeerCount = NumReindeer
                 THEN /\ reindeerCount' = 0
                      /\ reindeerWait' = reindeerWait + (NumReindeer - 1)
                      /\ pc' = [pc EXCEPT !["santa"] = "S_harness"]
                      /\ UNCHANGED elfWait
                 ELSE /\ elfWait' = elfWait + (GroupSize - 1)
                      /\ pc' = [pc EXCEPT !["santa"] = "S_invite"]
                      /\ UNCHANGED << reindeerWait, reindeerCount >>
           /\ UNCHANGED << santaSem, harness, unharness, elfLock, inviteIn, 
                           showOut, reindeerDone, elfDone, elfCount, 
                           delivering, consulting >>

S_harness == /\ pc["santa"] = "S_harness"
             /\ harness' = harness + NumReindeer
             /\ pc' = [pc EXCEPT !["santa"] = "S_countHarnessed"]
             /\ UNCHANGED << santaSem, reindeerWait, unharness, elfLock, 
                             elfWait, inviteIn, showOut, reindeerDone, elfDone, 
                             reindeerCount, elfCount, delivering, consulting >>

S_countHarnessed == /\ pc["santa"] = "S_countHarnessed"
                    /\ reindeerDone >= NumReindeer
                    /\ reindeerDone' = reindeerDone - NumReindeer
                    /\ pc' = [pc EXCEPT !["santa"] = "S_deliver"]
                    /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                                    elfLock, elfWait, inviteIn, showOut, 
                                    elfDone, reindeerCount, elfCount, 
                                    delivering, consulting >>

S_deliver == /\ pc["santa"] = "S_deliver"
             /\ delivering' = TRUE
             /\ pc' = [pc EXCEPT !["santa"] = "S_unharness"]
             /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                             elfLock, elfWait, inviteIn, showOut, reindeerDone, 
                             elfDone, reindeerCount, elfCount, consulting >>

S_unharness == /\ pc["santa"] = "S_unharness"
               /\ delivering' = FALSE
               /\ unharness' = unharness + NumReindeer
               /\ pc' = [pc EXCEPT !["santa"] = "S_countUnharnessed"]
               /\ UNCHANGED << santaSem, reindeerWait, harness, elfLock, 
                               elfWait, inviteIn, showOut, reindeerDone, 
                               elfDone, reindeerCount, elfCount, consulting >>

S_countUnharnessed == /\ pc["santa"] = "S_countUnharnessed"
                      /\ reindeerDone >= NumReindeer
                      /\ reindeerDone' = reindeerDone - NumReindeer
                      /\ pc' = [pc EXCEPT !["santa"] = "S_sleep"]
                      /\ UNCHANGED << santaSem, reindeerWait, harness, 
                                      unharness, elfLock, elfWait, inviteIn, 
                                      showOut, elfDone, reindeerCount, 
                                      elfCount, delivering, consulting >>

S_invite == /\ pc["santa"] = "S_invite"
            /\ inviteIn' = inviteIn + GroupSize
            /\ pc' = [pc EXCEPT !["santa"] = "S_countIn"]
            /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                            elfLock, elfWait, showOut, reindeerDone, elfDone, 
                            reindeerCount, elfCount, delivering, consulting >>

S_countIn == /\ pc["santa"] = "S_countIn"
             /\ elfDone >= GroupSize
             /\ elfDone' = elfDone - GroupSize
             /\ pc' = [pc EXCEPT !["santa"] = "S_consult"]
             /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                             elfLock, elfWait, inviteIn, showOut, reindeerDone, 
                             reindeerCount, elfCount, delivering, consulting >>

S_consult == /\ pc["santa"] = "S_consult"
             /\ consulting' = TRUE
             /\ pc' = [pc EXCEPT !["santa"] = "S_showOut"]
             /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                             elfLock, elfWait, inviteIn, showOut, reindeerDone, 
                             elfDone, reindeerCount, elfCount, delivering >>

S_showOut == /\ pc["santa"] = "S_showOut"
             /\ consulting' = FALSE
             /\ showOut' = showOut + GroupSize
             /\ pc' = [pc EXCEPT !["santa"] = "S_countOut"]
             /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                             elfLock, elfWait, inviteIn, reindeerDone, elfDone, 
                             reindeerCount, elfCount, delivering >>

S_countOut == /\ pc["santa"] = "S_countOut"
              /\ elfDone >= GroupSize
              /\ elfDone' = elfDone - GroupSize
              /\ elfCount' = 0
              /\ elfLock' = elfLock + 1
              /\ pc' = [pc EXCEPT !["santa"] = "S_sleep"]
              /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                              elfWait, inviteIn, showOut, reindeerDone, 
                              reindeerCount, delivering, consulting >>

santa == S_sleep \/ S_check \/ S_harness \/ S_countHarnessed \/ S_deliver
            \/ S_unharness \/ S_countUnharnessed \/ S_invite \/ S_countIn
            \/ S_consult \/ S_showOut \/ S_countOut

R_vacation(self) == /\ pc[self] = "R_vacation"
                    /\ pc' = [pc EXCEPT ![self] = "R_return"]
                    /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                                    elfLock, elfWait, inviteIn, showOut, 
                                    reindeerDone, elfDone, reindeerCount, 
                                    elfCount, delivering, consulting >>

R_return(self) == /\ pc[self] = "R_return"
                  /\ reindeerCount' = reindeerCount + 1
                  /\ IF reindeerCount' = NumReindeer
                        THEN /\ santaSem' = santaSem + 1
                             /\ pc' = [pc EXCEPT ![self] = "R_harness"]
                        ELSE /\ pc' = [pc EXCEPT ![self] = "R_wait"]
                             /\ UNCHANGED santaSem
                  /\ UNCHANGED << reindeerWait, harness, unharness, elfLock, 
                                  elfWait, inviteIn, showOut, reindeerDone, 
                                  elfDone, elfCount, delivering, consulting >>

R_wait(self) == /\ pc[self] = "R_wait"
                /\ reindeerWait > 0
                /\ reindeerWait' = reindeerWait - 1
                /\ pc' = [pc EXCEPT ![self] = "R_harness"]
                /\ UNCHANGED << santaSem, harness, unharness, elfLock, elfWait, 
                                inviteIn, showOut, reindeerDone, elfDone, 
                                reindeerCount, elfCount, delivering, 
                                consulting >>

R_harness(self) == /\ pc[self] = "R_harness"
                   /\ harness > 0
                   /\ harness' = harness - 1
                   /\ pc' = [pc EXCEPT ![self] = "R_deliver"]
                   /\ UNCHANGED << santaSem, reindeerWait, unharness, elfLock, 
                                   elfWait, inviteIn, showOut, reindeerDone, 
                                   elfDone, reindeerCount, elfCount, 
                                   delivering, consulting >>

R_deliver(self) == /\ pc[self] = "R_deliver"
                   /\ reindeerDone' = reindeerDone + 1
                   /\ pc' = [pc EXCEPT ![self] = "R_unharness"]
                   /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                                   elfLock, elfWait, inviteIn, showOut, 
                                   elfDone, reindeerCount, elfCount, 
                                   delivering, consulting >>

R_unharness(self) == /\ pc[self] = "R_unharness"
                     /\ unharness > 0
                     /\ unharness' = unharness - 1
                     /\ pc' = [pc EXCEPT ![self] = "R_leave"]
                     /\ UNCHANGED << santaSem, reindeerWait, harness, elfLock, 
                                     elfWait, inviteIn, showOut, reindeerDone, 
                                     elfDone, reindeerCount, elfCount, 
                                     delivering, consulting >>

R_leave(self) == /\ pc[self] = "R_leave"
                 /\ reindeerDone' = reindeerDone + 1
                 /\ pc' = [pc EXCEPT ![self] = "R_vacation"]
                 /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                                 elfLock, elfWait, inviteIn, showOut, elfDone, 
                                 reindeerCount, elfCount, delivering, 
                                 consulting >>

reindeer(self) == R_vacation(self) \/ R_return(self) \/ R_wait(self)
                     \/ R_harness(self) \/ R_deliver(self)
                     \/ R_unharness(self) \/ R_leave(self)

E_work(self) == /\ pc[self] = "E_work"
                /\ pc' = [pc EXCEPT ![self] = "E_lock"]
                /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                                elfLock, elfWait, inviteIn, showOut, 
                                reindeerDone, elfDone, reindeerCount, elfCount, 
                                delivering, consulting >>

E_lock(self) == /\ pc[self] = "E_lock"
                /\ elfLock > 0
                /\ elfLock' = elfLock - 1
                /\ pc' = [pc EXCEPT ![self] = "E_count"]
                /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                                elfWait, inviteIn, showOut, reindeerDone, 
                                elfDone, reindeerCount, elfCount, delivering, 
                                consulting >>

E_count(self) == /\ pc[self] = "E_count"
                 /\ elfCount' = elfCount + 1
                 /\ IF elfCount' = GroupSize
                       THEN /\ santaSem' = santaSem + 1
                            /\ pc' = [pc EXCEPT ![self] = "E_in"]
                            /\ UNCHANGED elfLock
                       ELSE /\ elfLock' = elfLock + 1
                            /\ pc' = [pc EXCEPT ![self] = "E_wait"]
                            /\ UNCHANGED santaSem
                 /\ UNCHANGED << reindeerWait, harness, unharness, elfWait, 
                                 inviteIn, showOut, reindeerDone, elfDone, 
                                 reindeerCount, delivering, consulting >>

E_wait(self) == /\ pc[self] = "E_wait"
                /\ elfWait > 0
                /\ elfWait' = elfWait - 1
                /\ pc' = [pc EXCEPT ![self] = "E_in"]
                /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                                elfLock, inviteIn, showOut, reindeerDone, 
                                elfDone, reindeerCount, elfCount, delivering, 
                                consulting >>

E_in(self) == /\ pc[self] = "E_in"
              /\ inviteIn > 0
              /\ inviteIn' = inviteIn - 1
              /\ pc' = [pc EXCEPT ![self] = "E_consult"]
              /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                              elfLock, elfWait, showOut, reindeerDone, elfDone, 
                              reindeerCount, elfCount, delivering, consulting >>

E_consult(self) == /\ pc[self] = "E_consult"
                   /\ elfDone' = elfDone + 1
                   /\ pc' = [pc EXCEPT ![self] = "E_out"]
                   /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                                   elfLock, elfWait, inviteIn, showOut, 
                                   reindeerDone, reindeerCount, elfCount, 
                                   delivering, consulting >>

E_out(self) == /\ pc[self] = "E_out"
               /\ showOut > 0
               /\ showOut' = showOut - 1
               /\ pc' = [pc EXCEPT ![self] = "E_leave"]
               /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                               elfLock, elfWait, inviteIn, reindeerDone, 
                               elfDone, reindeerCount, elfCount, delivering, 
                               consulting >>

E_leave(self) == /\ pc[self] = "E_leave"
                 /\ elfDone' = elfDone + 1
                 /\ pc' = [pc EXCEPT ![self] = "E_work"]
                 /\ UNCHANGED << santaSem, reindeerWait, harness, unharness, 
                                 elfLock, elfWait, inviteIn, showOut, 
                                 reindeerDone, reindeerCount, elfCount, 
                                 delivering, consulting >>

elf(self) == E_work(self) \/ E_lock(self) \/ E_count(self) \/ E_wait(self)
                \/ E_in(self) \/ E_consult(self) \/ E_out(self)
                \/ E_leave(self)

Next == santa
           \/ (\E self \in Reindeer: reindeer(self))
           \/ (\E self \in Elves: elf(self))

Spec == /\ Init /\ [][Next]_vars
        /\ WF_vars(santa)
        /\ \A self \in Reindeer : WF_vars(reindeer(self))
        /\ \A self \in Elves : WF_vars(elf(self))

\* END TRANSLATION

Perms == Permutations(Reindeer) \cup Permutations(Elves)
=============================================================================
