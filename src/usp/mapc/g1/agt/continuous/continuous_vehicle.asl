// ============================================================================
// Continuous 4-Squad BDI Agent for MAPC 2016 (2026 Evolution)
// Autonomous battery management, dynamic pricedJob claiming across 4 squads,
// fog-of-war aware shop selection, and continuous production/delivery loops.
// ============================================================================

{ include("../actions.asl") }

/* ---------------- Helper Rules ---------------- */

min_val(A, B, A) :- A <= B.
min_val(A, B, B) :- A > B.

my_item_qty(Item, Q) :- item(Item, Q).
my_item_qty(Item, 0) :- not item(Item, _).

dist2(Lat1, Lon1, Lat2, Lon2, D) :-
    D = (Lat1 - Lat2) * (Lat1 - Lat2) + (Lon1 - Lon2) * (Lon1 - Lon2).

closest_charging(BestId) :-
    lat(MyLat) & lon(MyLon) &
    chargingStation(BestId, CLat, CLon, _, _, Slots) & Slots >= 2 &
    dist2(MyLat, MyLon, CLat, CLon, BestD) &
    not (chargingStation(OtherId, OLat, OLon, _, _, OSlots) & OSlots >= 2 &
         OtherId \== BestId &
         dist2(MyLat, MyLon, OLat, OLon, OD) &
         OD < BestD).

closest_charging(BestId) :-
    chargingStation(BestId, _, _, _, _, _).

// In MASSim 2016, remote shops report Price=0, Amount=0 until visited.
// Agents share overpriced_shop(Shop) via broadcast upon discovering rip-off prices.
candidate_shop(ItemId, ShopId, Lat, Lon) :-
    shop(ShopId, Lat, Lon, Items) &
    .member(item(ItemId, _, _, _), Items) &
    not empty_shop(ShopId, ItemId) &
    not overpriced_shop(ShopId).

candidate_shop_fallback(ItemId, ShopId) :-
    shop(ShopId, _, _, Items) &
    .member(item(ItemId, _, _, _), Items) &
    not empty_shop(ShopId, ItemId).

// Prefer closest fair-priced candidate shop that sells ItemId
best_shop(ItemId, BestShop) :-
    lat(MyLat) & lon(MyLon) &
    candidate_shop(ItemId, BestShop, SLat, SLon) &
    dist2(MyLat, MyLon, SLat, SLon, BestD) &
    not (candidate_shop(ItemId, OtherShop, OLat, OLon) &
         OtherShop \== BestShop &
         dist2(MyLat, MyLon, OLat, OLon, OD) &
         OD < BestD).

best_shop(ItemId, BestShop) :-
    candidate_shop_fallback(ItemId, BestShop).

pick_workshop(workshop1) :- workshop(workshop1, _, _, _).
pick_workshop(Ws) :- workshop(Ws, _, _, _).

eligible_job(JobId, Storage, Reward, Items) :-
    step(Cur) &
    pricedJob(JobId, Storage, Begin, End, Reward, Items) &
    Cur >= Begin &
    (End - Cur) > 45 &
    not job_taken(JobId, _) &
    not my_done_job(JobId).

best_eligible_job(BestJob, BestStorage, BestReward, BestItems) :-
    eligible_job(BestJob, BestStorage, BestReward, BestItems) &
    not (eligible_job(OtherJob, _, OtherReward, _) &
         OtherJob \== BestJob &
         OtherReward > BestReward).

/* ---------------- EIS Registration & Lifecycle ---------------- */

+!register_EIS(E)
<-  .my_name(Me);
    .concat("perso_art_", Me, AName);
    makeArtifact(AName, "usp.mapc.g1.env.EISArtifact", [], AId);
    focus(AId);
    registerEISEntity(E).

+role(Role, Speed, LoadCap, BatteryCap, Tools)
<-  .print("Got role: ", Role, " (cap=", LoadCap, ", bat=", BatteryCap, ")").

+simEnd
<-  .print("-------------------- END OF SIMULATION ROUND ----------------");
    .drop_desire(operate_round(_));
    .abolish(my_done_job(_)[source(_)]);
    .abolish(job_taken(_, _)[source(_)]);
    .abolish(claiming_job(_, _)[source(_)]);
    .abolish(empty_shop(_, _)[source(_)]);
    .abolish(overpriced_shop(_)[source(_)]);
    .abolish(worker_ready(_)[source(_)]);
    .abolish(worker_task(_)[source(_)]);
    .abolish(order_done(_, _)[source(_)]);
    .abolish(m3_at_ws(_, _)[source(_)]);
    .abolish(m3_done(_)[source(_)]);
    .abolish(go_assist(_, _, _)[source(_)]);
    !restart_when_ready.

+!restart_when_ready : squad_role(Role) & simStart
<-  !operate_round(Role).
+!restart_when_ready : squad_role(Role)
<-  .wait({+simStart});
    !operate_round(Role).
+!restart_when_ready.

+!wait_sim_ready : step(_) & role(_, _, _, _, _).
+!wait_sim_ready <- .wait({+step(_)}); !wait_sim_ready.

+!wait_belief(B) : B.
+!wait_belief(B) <- !skip; !wait_belief(B).

// Single-turn action execution without infinite retry on logical failures
+!onceAction(ActTerm)
    : step(S)
<-  action(ActTerm);
    .wait({+step(_)}).
+!onceAction(ActTerm)
<-  .wait({+step(_)});
    !onceAction(ActTerm).

/* ---------------- Autonomous Battery & Fast Navigation ---------------- */

// Call breakdown service for serviceTime (25) consecutive steps until recharged
+!recover_breakdown : charge(C) & C > 0.
+!recover_breakdown
<-  .print("Bateria zerada! Chamando socorro e aguardando reboque...");
    !wait_tow(30);
    !recover_breakdown.

+!wait_tow(0).
+!wait_tow(_) : charge(C) & C > 0.
+!wait_tow(N) <- !onceAction(call_breakdown_service); !wait_tow(N - 1).

+!ensure_battery
    : charge(0)
<-  !recover_breakdown;
    !ensure_battery.

+!ensure_battery
    : charge(C) & role(_, _, _, MaxCap, _) & (C * 100) < (MaxCap * 48) & closest_charging(St)
<-  .print("Bateria em ", C, "/", MaxCap, ", indo recarregar em ", St);
    !raw_goto(St);
    !charge_station_loop(MaxCap, 30).

+!ensure_battery.

+!charge_station_loop(_, 0).
+!charge_station_loop(MaxCap, _)
    : charge(C) & (C * 100) >= (MaxCap * 85)
<-  .print("Bateria recarregada (", C, "/", MaxCap, ")!").
+!charge_station_loop(MaxCap, Tries)
<-  !onceAction(charge);
    !continue_charging(MaxCap, Tries - 1).

+!continue_charging(_, 0).
+!continue_charging(MaxCap, _)
    : charge(C) & (C * 100) >= (MaxCap * 85)
<-  .print("Bateria recarregada (", C, "/", MaxCap, ")!").
+!continue_charging(MaxCap, Left)
<-  !onceAction(continue);
    !continue_charging(MaxCap, Left - 1).

+!travel(FacilityId) : inFacility(FacilityId).
+!travel(FacilityId)
<-  !ensure_battery;
    !raw_goto(FacilityId).

+!raw_goto(FacilityId) : inFacility(FacilityId).
+!raw_goto(FacilityId)
    : charge(0)
<-  !recover_breakdown;
    !raw_goto(FacilityId).
+!raw_goto(FacilityId)
<-  !onceAction(goto(facility(FacilityId)));
    !follow_route(FacilityId, 35).

+!follow_route(FacilityId, _) : inFacility(FacilityId).
+!follow_route(FacilityId, 0) <- !raw_goto(FacilityId).
+!follow_route(FacilityId, _)
    : charge(0)
<-  !recover_breakdown;
    !raw_goto(FacilityId).
+!follow_route(FacilityId, _)
    : routeLength(0) & not inFacility(FacilityId)
<-  !raw_goto(FacilityId).
+!follow_route(FacilityId, StepsLeft)
<-  !onceAction(continue);
    !follow_route(FacilityId, StepsLeft - 1).

/* ---------------- Smart Fog-of-War Buying & Safe Delivery ---------------- */

+!acquire_shop_item(Item, TargetTotal)
    : my_item_qty(Item, Cur) & Cur >= TargetTotal
<-  -empty_shop(_, Item).

+!acquire_shop_item(Item, TargetTotal)
    : my_item_qty(Item, Cur) & Cur < TargetTotal & best_shop(Item, Shop)
<-  Need = TargetTotal - Cur;
    !travel(Shop);
    !try_buy_here(Shop, Item, Need);
    !acquire_shop_item(Item, TargetTotal).

// All known shops were temporarily out of stock -> clear blacklist, wait 2 steps for restock, retry
+!acquire_shop_item(Item, TargetTotal)
<-  -empty_shop(_, Item);
    !skip;
    !skip;
    !acquire_shop_item(Item, TargetTotal).

+!try_buy_here(Shop, _, _)
    : shop(Shop, _, _, Items) & .member(item(base1, Price, _, _), Items) & Price > 25 & not overpriced_shop(Shop)
<-  .print("Alerta ao time: ", Shop, " tem precos abusivos! Evitando.");
    +overpriced_shop(Shop);
    .broadcast(tell, overpriced_shop(Shop)).

+!try_buy_here(Shop, Item, Need)
    : shop(Shop, _, _, Items) & .member(item(Item, _, Avail, _), Items) & Avail > 0
<-  ?min_val(Need, Avail, BuyQ);
    !onceAction(buy(item(Item), amount(BuyQ)));
    !check_buy_outcome(Shop, Item).

+!try_buy_here(Shop, Item, _)
<-  +empty_shop(Shop, Item).

+!check_buy_outcome(_, _) : lastActionResult(successful).
+!check_buy_outcome(Shop, Item) : lastActionResult(failed_item_amount)
<-  +empty_shop(Shop, Item).
+!check_buy_outcome(_, _).

// Delivery tolerant to job expiration/completion
+!safe_deliver(JobId, _)
    : not pricedJob(JobId, _, _, _, _, _).

+!safe_deliver(JobId, Storage)
<-  !travel(Storage);
    !attempt_deliver(JobId, 4).

+!attempt_deliver(_, 0).
+!attempt_deliver(JobId, _) : not pricedJob(JobId, _, _, _, _, _).
+!attempt_deliver(JobId, Tries)
<-  !onceAction(deliver_job(job(JobId)));
    !check_deliver_result(JobId, Tries).

+!check_deliver_result(JobId, _) : lastActionResult(successful)
<-  ?step(S);
    .print(">>> ENTREGA REALIZADA COM SUCESSO (", JobId, ") no step ", S, "! <<<").
+!check_deliver_result(JobId, Tries) : lastActionResult(failed_random) & Tries > 1
<-  !attempt_deliver(JobId, Tries - 1).
+!check_deliver_result(_, _).

/* ---------------- Synchronized Step Action for M3 ---------------- */

+!step_action_at(TargetStep, ActTerm)
<-  !wait_step_ge(TargetStep);
    !onceAction(ActTerm).

+!wait_step_ge(TargetStep) : step(S) & S >= TargetStep.
+!wait_step_ge(TargetStep) <- !skip; !wait_step_ge(TargetStep).

/* ---------------- Worker Roles (Drone, Moto, Truck) ---------------- */

+!runSquadDrone
<-  +squad_role(drone);
    !operate_round(drone).

+!operate_round(drone)
<-  !wait_sim_ready;
    ?my_squad(Sq, Leader, _, _, _, _);
    !acquire_shop_item(tool1, 1);
    .print("[Squad ", Sq, " Drone] Pronto com tool1!");
    .send(Leader, tell, worker_ready(drone));
    !idle_worker_loop.

+!runSquadMoto
<-  +squad_role(moto);
    !operate_round(moto).

+!operate_round(moto)
<-  !wait_sim_ready;
    ?my_squad(Sq, Leader, _, _, _, _);
    !acquire_shop_item(tool3, 1);
    .print("[Squad ", Sq, " Moto] Pronta com tool3!");
    .send(Leader, tell, worker_ready(moto));
    !idle_worker_loop.

+!runSquadTruck
<-  +squad_role(truck);
    !operate_round(truck).

+!operate_round(truck)
<-  !wait_sim_ready;
    ?my_squad(Sq, Leader, _, _, _, _);
    .print("[Squad ", Sq, " Truck] Pronto para carga pesada!");
    .send(Leader, tell, worker_ready(truck));
    !idle_worker_loop.

+!idle_worker_loop
    : worker_task(Task)
<-  -worker_task(Task);
    !run_worker_task(Task);
    !idle_worker_loop.
+!idle_worker_loop
<-  !ensure_battery;
    !skip;
    !idle_worker_loop.

// Enqueue worker orders on the single worker loop intention so they never send a second
// EIS action in the same step while idle_worker_loop is inside !skip
+!order_m1(Tag, JobId, Storage, Qty) <- +worker_task(order_m1(Tag, JobId, Storage, Qty)).
+!order_m2(Tag, JobId, Storage, Qty) <- +worker_task(order_m2(Tag, JobId, Storage, Qty)).
+!order_base3(Tag, JobId, Storage, Qty) <- +worker_task(order_base3(Tag, JobId, Storage, Qty)).
+!prep_m3_drone(Tag, Ws) <- +worker_task(prep_m3_drone(Tag, Ws)).
+!prep_m3_moto(Tag, Ws)  <- +worker_task(prep_m3_moto(Tag, Ws)).
+!prep_m3_truck(Tag, Ws) <- +worker_task(prep_m3_truck(Tag, Ws)).

// Drone order: produce Qty of material1 and deliver directly to Storage
+!run_worker_task(order_m1(Tag, JobId, Storage, Qty))
<-  ?my_squad(_, Leader, _, _, _, _);
    !produce_m1_loop(JobId, Storage, Qty);
    .send(Leader, tell, order_done(Tag, drone)).

+!produce_m1_loop(_, _, 0).
+!produce_m1_loop(JobId, _, _) : not pricedJob(JobId, _, _, _, _, _).
+!produce_m1_loop(JobId, Storage, Rem)
<-  ?min_val(Rem, 3, Batch);
    !make_m1_units(Batch);
    !safe_deliver(JobId, Storage);
    !produce_m1_loop(JobId, Storage, Rem - Batch).

+!make_m1_units(0).
+!make_m1_units(N)
    : my_item_qty(material1, Before)
<-  !acquire_shop_item(base1, 5);
    ?pick_workshop(Ws);
    !travel(Ws);
    !assemble_single(material1, Before + 1, 5);
    !make_m1_units(N - 1).

// Moto order: produce Qty of material2 and deliver directly to Storage
+!run_worker_task(order_m2(Tag, JobId, Storage, Qty))
<-  ?my_squad(_, Leader, _, _, _, _);
    !produce_m2_loop(JobId, Storage, Qty);
    .send(Leader, tell, order_done(Tag, moto)).

+!produce_m2_loop(_, _, 0).
+!produce_m2_loop(JobId, _, _) : not pricedJob(JobId, _, _, _, _, _).
+!produce_m2_loop(JobId, Storage, Rem)
<-  ?min_val(Rem, 3, Batch);
    !make_m2_units(Batch);
    !safe_deliver(JobId, Storage);
    !produce_m2_loop(JobId, Storage, Rem - Batch).

+!make_m2_units(0).
+!make_m2_units(N)
    : my_item_qty(material2, Before)
<-  !acquire_shop_item(base1, 10);
    ?pick_workshop(Ws);
    !travel(Ws);
    !assemble_single(material2, Before + 1, 5);
    !make_m2_units(N - 1).

+!assemble_single(Prod, TargetQty, _) : my_item_qty(Prod, Q) & Q >= TargetQty.
+!assemble_single(_, _, 0).
+!assemble_single(Prod, TargetQty, Tries)
<-  !onceAction(assemble(item(Prod)));
    !assemble_single(Prod, TargetQty, Tries - 1).

// Truck order: buy heavy base3 and deliver directly to Storage
+!run_worker_task(order_base3(Tag, JobId, Storage, Qty))
<-  ?my_squad(_, Leader, _, _, _, _);
    !produce_b3_loop(JobId, Storage, Qty);
    .send(Leader, tell, order_done(Tag, truck)).

+!produce_b3_loop(_, _, 0).
+!produce_b3_loop(JobId, _, _) : not pricedJob(JobId, _, _, _, _, _).
+!produce_b3_loop(JobId, Storage, Rem)
<-  ?min_val(Rem, 3, Batch);
    !acquire_shop_item(base3, Batch);
    !safe_deliver(JobId, Storage);
    !produce_b3_loop(JobId, Storage, Rem - Batch).

// M3 Cooperative Helpers (Drone, Moto, Truck)
+!run_worker_task(prep_m3_drone(Tag, Ws))
<-  ?my_squad(_, Leader, _, _, _, _);
    !ensure_m1_stock(2);
    !travel(Ws);
    .send(Leader, tell, m3_at_ws(Tag, drone));
    !assist_m3_wait(Tag).

+!ensure_m1_stock(Target) : my_item_qty(material1, Q) & Q >= Target.
+!ensure_m1_stock(Target)
    : my_item_qty(material1, Before)
<-  !acquire_shop_item(base1, 5);
    ?pick_workshop(Ws);
    !travel(Ws);
    !assemble_single(material1, Before + 1, 5);
    !ensure_m1_stock(Target).

+!run_worker_task(prep_m3_moto(Tag, Ws))
<-  ?my_squad(_, Leader, _, _, _, _);
    !acquire_shop_item(base2, 2);
    !travel(Ws);
    .send(Leader, tell, m3_at_ws(Tag, moto));
    !assist_m3_wait(Tag).

+!run_worker_task(prep_m3_truck(Tag, Ws))
<-  ?my_squad(_, Leader, _, _, _, _);
    !acquire_shop_item(base3, 1);
    !travel(Ws);
    .send(Leader, tell, m3_at_ws(Tag, truck));
    !assist_m3_wait(Tag).

+!assist_m3_wait(Tag) : m3_done(Tag)
<-  -m3_done(Tag)[source(_)];
    -go_assist(Tag, _, _)[source(_)].

+!assist_m3_wait(Tag) : go_assist(Tag, LeaderEnt, StepTarget)
<-  -go_assist(Tag, LeaderEnt, StepTarget)[source(_)];
    !step_action_at(StepTarget, assist_assemble(assembler(LeaderEnt)));
    !assist_m3_wait(Tag).

+!assist_m3_wait(Tag)
<-  !skip;
    !assist_m3_wait(Tag).

/* ---------------- Squad Leader Role (Car) ---------------- */

+!runSquadLeader
<-  +squad_role(leader);
    !operate_round(leader).

+!operate_round(leader)
<-  !wait_sim_ready;
    ?my_squad(Sq, _, _, _, _, _);
    !stagger_steps(Sq - 1);
    !acquire_shop_item(tool2, 1);
    .print("[Squad ", Sq, " Leader] Com tool2! Aguardando equipe ficar pronta...");
    !wait_belief(worker_ready(drone) & worker_ready(moto) & worker_ready(truck));
    .print("=== [Squad ", Sq, "] ESQUADRAO COMPLETO! Iniciando atendimento continuo ===");
    !leader_job_cycle(1).

+!stagger_steps(0).
+!stagger_steps(N) : N > 0 <- !skip; !stagger_steps(N - 1).

+!leader_job_cycle(Seq)
    : best_eligible_job(JobId, Storage, Reward, Items)
<-  ?my_squad(Sq, _, _, _, _, _);
    .broadcast(tell, claiming_job(JobId, Sq));
    !skip;
    !confirm_and_execute_job(Seq, JobId, Storage, Reward, Items).

+!leader_job_cycle(Seq)
<-  !ensure_battery;
    !skip;
    !leader_job_cycle(Seq).

+!confirm_and_execute_job(Seq, JobId, Storage, Reward, Items)
    : my_squad(Sq, _, _, _, _, _) &
      not job_taken(JobId, _) &
      not (claiming_job(JobId, OtherSq) & OtherSq < Sq)
<-  .broadcast(tell, job_taken(JobId, Sq));
    .broadcast(untell, claiming_job(JobId, Sq));
    +job_taken(JobId, Sq);
    .print("=== [Squad ", Sq, "] ASSUMIU PEDIDO ", JobId, " (Recompensa $", Reward, ", destino ", Storage, "): ", Items, " ===");
    !execute_job_items(Seq * 100, JobId, Storage, Items);
    +my_done_job(JobId);
    .print("=== [Squad ", Sq, "] FINALIZOU PEDIDO ", JobId, "! Partindo para o proximo... ===");
    !leader_job_cycle(Seq + 1).

+!confirm_and_execute_job(Seq, JobId, _, _, _)
<-  ?my_squad(Sq, _, _, _, _, _);
    .broadcast(untell, claiming_job(JobId, Sq));
    !skip;
    !leader_job_cycle(Seq).

+!execute_job_items(_, _, _, []).
+!execute_job_items(_, JobId, _, _) : not pricedJob(JobId, _, _, _, _, _).
+!execute_job_items(Tag, JobId, Storage, [item(material1, Qty) | Rest])
<-  ?my_squad(_, _, _, Drone, _, _);
    .send(Drone, achieve, order_m1(Tag, JobId, Storage, Qty));
    !wait_belief(order_done(Tag, drone));
    -order_done(Tag, drone)[source(_)];
    !execute_job_items(Tag + 1, JobId, Storage, Rest).

+!execute_job_items(Tag, JobId, Storage, [item(material2, Qty) | Rest])
<-  ?my_squad(_, _, _, _, Moto, _);
    .send(Moto, achieve, order_m2(Tag, JobId, Storage, Qty));
    !wait_belief(order_done(Tag, moto));
    -order_done(Tag, moto)[source(_)];
    !execute_job_items(Tag + 1, JobId, Storage, Rest).

+!execute_job_items(Tag, JobId, Storage, [item(base3, Qty) | Rest])
<-  ?my_squad(_, _, _, _, _, Truck);
    .send(Truck, achieve, order_base3(Tag, JobId, Storage, Qty));
    !wait_belief(order_done(Tag, truck));
    -order_done(Tag, truck)[source(_)];
    !execute_job_items(Tag + 1, JobId, Storage, Rest).

+!execute_job_items(Tag, JobId, Storage, [item(material3, Qty) | Rest])
<-  !produce_m3_loop(Tag, JobId, Storage, Qty);
    !execute_job_items(Tag + 10, JobId, Storage, Rest).

+!execute_job_items(Tag, JobId, Storage, [item(BaseItem, Qty) | Rest])
<-  !acquire_shop_item(BaseItem, Qty);
    !safe_deliver(JobId, Storage);
    !execute_job_items(Tag + 1, JobId, Storage, Rest).

+!produce_m3_loop(_, _, _, 0).
+!produce_m3_loop(_, JobId, _, _) : not pricedJob(JobId, _, _, _, _, _).
+!produce_m3_loop(Tag, JobId, Storage, Rem)
<-  ?my_squad(Sq, _, LeaderEnt, Drone, Moto, Truck);
    ?pick_workshop(Ws);
    .print("[Squad ", Sq, "] Coordenando montagem de material3 em ", Ws);
    .send(Drone, achieve, prep_m3_drone(Tag, Ws));
    .send(Moto,  achieve, prep_m3_moto(Tag, Ws));
    .send(Truck, achieve, prep_m3_truck(Tag, Ws));
    !travel(Ws);
    !wait_belief(m3_at_ws(Tag, drone) & m3_at_ws(Tag, moto) & m3_at_ws(Tag, truck));
    -m3_at_ws(Tag, drone)[source(_)]; -m3_at_ws(Tag, moto)[source(_)]; -m3_at_ws(Tag, truck)[source(_)];
    ?my_item_qty(material3, BeforeM3);
    !sync_assemble_m3(Tag, LeaderEnt, Drone, Moto, Truck, BeforeM3 + 1, 5);
    .send(Drone, tell, m3_done(Tag));
    .send(Moto,  tell, m3_done(Tag));
    .send(Truck, tell, m3_done(Tag));
    !safe_deliver(JobId, Storage);
    !produce_m3_loop(Tag + 1, JobId, Storage, Rem - 1).

+!sync_assemble_m3(_, _, _, _, _, TargetQty, _)
    : my_item_qty(material3, Cur) & Cur >= TargetQty
<-  .print("material3 montado com sucesso!").
+!sync_assemble_m3(_, _, _, _, _, _, 0)
<-  .print("Aviso: tentativas de montagem de material3 esgotadas.").
+!sync_assemble_m3(Tag, LeaderEnt, Drone, Moto, Truck, TargetQty, Tries)
<-  ?step(CurS);
    StepTarget = CurS + 4;
    .send(Drone, tell, go_assist(Tag, LeaderEnt, StepTarget));
    .send(Moto,  tell, go_assist(Tag, LeaderEnt, StepTarget));
    .send(Truck, tell, go_assist(Tag, LeaderEnt, StepTarget));
    !step_action_at(StepTarget, assemble(item(material3)));
    !sync_assemble_m3(Tag, LeaderEnt, Drone, Moto, Truck, TargetQty, Tries - 1).

{ include("$jacamoJar/templates/common-cartago.asl") }
{ include("$jacamoJar/templates/common-moise.asl") }
{ include("$jacamoJar/templates/org-obedient.asl") }
