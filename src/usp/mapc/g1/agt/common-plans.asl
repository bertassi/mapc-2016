+simEnd
<-
	!end_round;
	!new_round;
.

+!new_round
<-  .print("-------------------- BEGIN OF NEW ROUND ----------------");
	.
	
+!end_round
<-
	.print("-------------------- END OF THE ROUND ----------------");
	.abolish(_[source(self)]);
	.abolish(_[source(X)]);
    .drop_all_intentions;
    .drop_all_desires;	
.

+lastActionResult(R) : R \== none & R \== successful <- .print("Resultado da última ação: ",R).

//// Avisa que a bateria acabou.
//+charge(C) : C == 0 <-	.print("Acabou a bateria.",C);
//						!call_breakdown_service.
//
//+role(_,_,_,R,_).
//
//// Procedimento para carga da bateria.
//+charge(C) : C <=R/2 <-	.print("Iniciando processo de carga da bateria...");
//						!charge.

+inFacility(FacilityId)
<-  .my_name(Me);
    .broadcast(achieve,update_location(Me,FacilityId));
. 

+!update_location(Ag,L)
<-   -ag_loc(Ag,_);
     +ag_loc(Ag,L);
.

+!all_at(Ags,Loc) : .count(.member(A,Ags) & ag_loc(A,Loc)) == .length(Ags).
+!all_at(Ags,Loc) 
<-  .findall(A, .member(A,Ags) & ag_loc(A,Loc),LAt);
    .difference(Ags,LAt,RAgs);
    ?step(S);
    .print("waiting ",RAgs," to arrive at ",Loc," -- step ",S);
    !skip;
    !all_at(Ags,Loc);
.


// waits for some belief, skip otherwise
+!wait_skip(B) : B.
+!wait_skip(B) <- !skip; !wait_skip(B).


+!skip_forever
<- !skip;
   !skip_forever;
.

+!buy_item(Item,Amount) : item(Item,A) & A >= Amount.
+!buy_item(Item,Amount) : step(_)
<-  ?find_shop(Item,S);
    !goto(S, 0);
    .print("ok, at ",S);
    !buy(Item,Amount);
    !buy_item(Item,Amount).
+!buy_item(Item,Amount) 
<-  .wait({+step(_)});
    !buy_item(Item,Amount).
