resident(574, name(salvatore,williams), [nrs,hep,mmi]).
resident(517, name(rosalie,frederick), [nrs,mmi]).
resident(126, name(indie,medrano), [mmi,nrs]).
resident(828, name(emma,tremmo), [obg,nrs]).
resident(403, name(aspyn,olson), [hep,nrs]).
resident(226, name(zev,jarvis), [mmi,hep,nrs]).
resident(913, name(camille,paquet), [obg,mmi,hep]).
resident(773, name(marie,clown), [obg]).
resident(616, name(laurent,robert), [obg,mmi,hep,nrs]).
resident(377, name(tom,tan), [mmi,obg]).
program(nrs, "Neurosurgery",          4, [574,517,403,828,226,126]).
program(obg, "Obstetrics and Gynecology", 3, [616,828,773,913]).
program(mmi, "Microbiology",          1, [574,517,226,913,377,126]).
program(hep, "Hematological Pathology",  2, [403,574,913,616,226]).


% writeMatchInfo(+ResidentID, +ProgramID)
%   Affiche une ligne de résultat formatée pour un jumelage.

writeMatchInfo(ResidentID, ProgramID) :-
    resident(ResidentID, name(FN,LN), _),
    program(ProgramID, TT, _, _),
    write(LN), write(','),
    write(FN), write(','),
    write(ResidentID), write(','),
    write(ProgramID), write(','),
    writeln(TT).


% find_index(+List, +Elem, -Index)
% Retourne l'indexe de Elem dans List.
% note: l'indexe commence a 1

find_index([H|_], H, 1) :- !.
find_index([_|T], X, R) :-
    find_index(T, X, R1),
    R is R1 + 1.


% rankInProgram(+ResidentID, +ProgramID, -Rank)
% Calcule le rang (Rank) d'un résident dans un programme
% échoue s'il n'est pas dans la liste.

rankInProgram(ResidentID, ProgramID, Rank) :-
    program(ProgramID, _, _, ROL),
    find_index(ROL, ResidentID, Rank).


% leastPreferred(+ProgramID, +ResidentIDsList, -LeastID, -Rank)
% Identifie le résident le moins préféré et son rang

leastPreferred(ProgramID, [H|T], LeastID, Rank) :-
    rankInProgram(H, ProgramID, R),
    lp_aux(ProgramID, T, H, R, LeastID, Rank).

% lpAux(+PID, +T, +H, +R, -LeastID, -Rank)
% prédicat auxiliaire pour leastPreffered 

% cas de base : lsite vide, donc le courrant est le plus pire.
lp_aux(_, [], CurrID, CurrR, CurrID, CurrR).

% cas 1 : le rang de H est plus haut que le pire connu.
lp_aux(PID, [H|T], _BestID, BestR, LeastID, Rank) :-
    rankInProgram(H, PID, R),
    R > BestR, 
    !,
    lp_aux(PID, T, H, R, LeastID, Rank).

% cas 2 : H n'est pas plus pire. On continue a travers la liste.
lp_aux(PID, [_|T], BestID, BestR, LeastID, Rank) :-
    lp_aux(PID, T, BestID, BestR, LeastID, Rank).


% matched(+ResidentID, -ProgramID, +Matchset)
%   Vérifie si un résident est jumelé a un programme. Si oui, on retourne le programme.


matched(ResidentID, ProgramID, Matchset) :-
    member(match(ProgramID, List), Matchset),
    member(ResidentID, List), 
    !.


% attempt_match(+ResidentID, +ProgramID, +M, -NewM)
% essaye de jumeler ResidentID au programme ProgramID.

% Cas 1 : place disponible dans le programme
attempt_match(RID, PID, M, NewM) :-
    program(PID, _, Cap, _),
    select(match(PID, List), M, RestM),
    length(List, L),
    L < Cap, 
    !,
    NewM = [match(PID, [RID|List])|RestM].

% Cas 2 : programme plein, mais RID est préféré au pire actuel
attempt_match(RID, PID, M, NewM) :-
    select(match(PID, List), M, RestM),
    rankInProgram(RID, PID, NewRank),
    leastPreferred(PID, List, WorstID, WorstRank),
    NewRank < WorstRank, 
    !,
    select(WorstID, List, UpdatedList),
    NewM = [match(PID, [RID|UpdatedList])|RestM].


% check_pref(+ResidentID, +ROL, +M, -NewM)
% essaye de jumeler le résident en ordre de son ROL.
% on retourune son programme si on peut lui trouver un programme.

% Cas 1 : plus de programme, on change pas NewM.
check_pref(_, [], M, M).

% Cas 2 : on peut jumeler le résident.
check_pref(RID, [PID|_], M, NewM) :-
    attempt_match(RID, PID, M, NewM), !.

% Cas 3 : on ne peut pas jumeler le résident.
check_pref(RID, [_|T], M, NewM) :-
    check_pref(RID, T, M, NewM).


% offer(+ResidentID, +M, -NewM)
% Si déjà jumelé → rien à faire.
% Si on est pas jumelé, on essaye de jumeler.

% Cas 1 : résident déjà apparié.
offer(RID, M, M) :-
    matched(RID, _, M), !.

% Cas 2 : résident libre → on cherche un programme.
offer(RID, M, NewM) :-
    resident(RID, _, ROL),
    check_pref(RID, ROL, M, NewM).


% do_offers(+ResidentsList, +M, -NewM)
% appel offer pour chaque résident dans la liste de résidents.

do_offers([], M, M).
do_offers([RID|T], M, FinalM) :-
    offer(RID, M, M1),
    do_offers(T, M1, FinalM).


% repeat(+ResidentsList, +M, -FinalM)
% répete do_offers jusqu'attend qu'il n'y a aucun change de programme.

repeat(Residents, M, M) :-
    do_offers(Residents, M, M), !.

repeat(Residents, M, FinalM) :-
    do_offers(Residents, M, M1),
    repeat(Residents, M1, FinalM).



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% LA SECTION DESSOUS A ÉTÉ GÉNÉRÉ PAR L'INTILIGENCE ARTIFICIELLE POUR IMPRIMER LES RÉSULTATS!!!!!!!!!!!!!


% print_results(+Matchset)
%   Affiche chaque jumelage, puis les résidents non appariés.

print_results(Matchset) :-
    % Affiche tous les résidents appariés
    forall(
        member(match(PID, List), Matchset),
        forall(member(RID, List), writeMatchInfo(RID, PID))
    ),
    % Collecte les résidents non appariés
    findall(RID, resident(RID, _, _), AllResidents),
    findall(RID,
            (member(RID, AllResidents), \+ matched(RID, _, Matchset)),
            Unmatched),
    % Affiche les non appariés
    forall(
        member(RID, Unmatched),
        (resident(RID, name(FN,LN), _),
         write(LN), write(','), write(FN), write(','),
         write(RID), write(','), write('XXX'), write(','),
         writeln('NOT_MATCHED'))
    ),
    % Calcule les places restantes
    findall(Rem,
            (member(match(PID, List), Matchset),
             program(PID, _, Cap, _),
             length(List, L),
             Rem is Cap - L),
            Rems),
    sumlist(Rems, TotalRem),
    length(Unmatched, NumUnmatched),
    write('Number of unmatched residents: '), writeln(NumUnmatched),
    write('Number of positions available: '), writeln(TotalRem).

% FIN DE SECTION GÉNÉRÉ PAR INTILIGENCE ARTIFICIELLE
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% gale_shapley
% éxécute l'algorithme et imprime la solution.

gale_shapley :-
    % etat initial
    findall(match(P,[]), program(P,_,_,_), InitM),
    % liste des résidents
    findall(RID, resident(RID,_,_), Residents),
    % répeter (le loop_
    repeat(Residents, InitM, FinalM),
    % imprimer résultats
    print_results(FinalM).