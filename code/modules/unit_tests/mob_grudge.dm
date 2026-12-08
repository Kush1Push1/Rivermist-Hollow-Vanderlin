/// A player lying still is spared; one who harms a mob loses that shelter with its pack for a while.
/datum/unit_test/mob_grudge_ends_lying_shelter

/datum/unit_test/mob_grudge_ends_lying_shelter/Run()
	var/datum/targetting_datum/basic/targetting = allocate(/datum/targetting_datum/basic)
	var/mob/living/carbon/human/species/goblin/npc/harmed = allocate(/mob/living/carbon/human/species/goblin/npc, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/species/goblin/npc/packmate = allocate(/mob/living/carbon/human/species/goblin/npc, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/species/goblin/npc/outsider = allocate(/mob/living/carbon/human/species/goblin/npc, run_loc_floor_bottom_left)
	harmed.set_faction(list("grudge_test_pack"))
	packmate.set_faction(list("grudge_test_pack"))
	outsider.set_faction(list("grudge_test_other"))
	var/mob/living/carbon/human/player = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	player.set_faction(list(FACTION_TOWN))
	player.ckey = "mob-grudge-test"
	player.set_body_position(LYING_DOWN)

	TEST_ASSERT(!targetting.can_attack(harmed, player), "Test setup: a lying unarmed player was not spared")
	harmed.ai_controller.on_pawn_attacked(harmed, player, 10)
	TEST_ASSERT(targetting.can_attack(harmed, player), "The harmed mob still spares a lying player who hurt it")
	TEST_ASSERT(targetting.can_attack(packmate, player), "A packmate still spares a lying player who hurt its pack")
	TEST_ASSERT(targetting.can_quickly_engage_target(packmate, player), "A packmate's quick check still spares the lying attacker")
	TEST_ASSERT(!targetting.can_attack(outsider, player), "A mob of another pack lost its mercy too")

	player.surrender()
	TEST_ASSERT(targetting.can_attack(harmed, player), "A yield shielded a player from a mob they had just hurt")
	var/list/grudges = harmed.ai_controller.blackboard[BB_MOB_GRUDGES]
	grudges[player] = world.time - MOB_GRUDGE_DURATION - 1
	TEST_ASSERT(!targetting.can_attack(harmed, player), "The grudge outlasted its time")
	player.rescind_surrender()
	player.ckey = null

/// A player who falls while a mob is after them gets one yield hint, then none for a minute.
/datum/unit_test/mob_grudge_yield_hint

/datum/unit_test/mob_grudge_yield_hint/Run()
	var/mob/living/carbon/human/species/goblin/npc/hunter = allocate(/mob/living/carbon/human/species/goblin/npc, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/player = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	player.ckey = "mob-grudge-hint-test"
	TEST_ASSERT(!player.maybe_show_yield_hint(), "A hint showed with no mob after the player")
	hunter.ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, player)
	TEST_ASSERT(player.maybe_show_yield_hint(), "No hint showed while a mob was after the player")
	TEST_ASSERT(!player.maybe_show_yield_hint(), "A second hint showed within the minute")
	hunter.ai_controller.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	player.ckey = null
