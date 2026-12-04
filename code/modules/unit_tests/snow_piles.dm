/// Snow piles are counted, respect the cap, form contiguous drifts, and stop slowing once walked on until they gain a layer.
/datum/unit_test/snow_piles
	var/old_max_snow_piles
	/// Test floor turfs whose outdoor state was replaced, each with its old state.
	var/list/old_outdoor_states = list()

/datum/unit_test/snow_piles/New()
	. = ..()
	old_max_snow_piles = SSParticleWeather.max_snow_piles

/datum/unit_test/snow_piles/Destroy()
	SSParticleWeather.max_snow_piles = old_max_snow_piles
	for(var/turf/exposed_turf as anything in old_outdoor_states)
		exposed_turf.outdoor_effect = old_outdoor_states[exposed_turf]
	return ..()

/datum/unit_test/snow_piles/Run()
	var/turf/first_turf = run_loc_floor_bottom_left
	var/turf/second_turf = get_step(first_turf, EAST)
	TEST_ASSERT(istype(second_turf), "No turf east of the test floor")
	var/list/room_turfs = block(run_loc_floor_bottom_left, run_loc_floor_top_right)
	for(var/turf/room_turf as anything in room_turfs)
		if(room_turf.snow)
			qdel(room_turf.snow)

	var/mob/living/carbon/human/walker = allocate(/mob/living/carbon/human, second_turf)
	var/base_slowdown = first_turf.get_slowdown(walker)
	var/datum/weather_effect/snow/effect = allocate(/datum/weather_effect/snow)
	var/count_before = SSParticleWeather.snow_pile_count

	var/obj/structure/snow/pile = allocate(/obj/structure/snow, first_turf, 1)
	TEST_ASSERT_EQUAL(first_turf.snow, pile, "A new pile did not register on its turf")
	TEST_ASSERT_EQUAL(SSParticleWeather.snow_pile_count, count_before + 1, "A new pile was not counted")

	SSParticleWeather.max_snow_piles = SSParticleWeather.snow_pile_count
	effect.effect_affect(second_turf)
	TEST_ASSERT_NULL(second_turf.snow, "A pile was placed with the cap reached")
	SSParticleWeather.max_snow_piles = old_max_snow_piles

	TEST_ASSERT(pile.object_slowdown > 0, "A fresh pile does not slow movement")
	TEST_ASSERT(first_turf.get_slowdown(walker) > base_slowdown, "A fresh pile does not slow movement on its turf")
	pile.Crossed(walker)
	TEST_ASSERT(pile.object_slowdown > 0, "One crossing packed the pile")
	pile.Crossed(walker)
	TEST_ASSERT_EQUAL(pile.object_slowdown, 0, "Two crossings did not pack the pile")
	TEST_ASSERT_EQUAL(first_turf.get_slowdown(walker), base_slowdown, "A packed pile still slows movement on its turf")

	pile.changing_layer(pile.bleed_layer + 1)
	TEST_ASSERT_EQUAL(pile.crossings, 0, "Gaining a layer did not reset the crossings")
	TEST_ASSERT(pile.object_slowdown > 0, "Gaining a layer did not restore the slowdown")

	qdel(pile)
	TEST_ASSERT_EQUAL(SSParticleWeather.snow_pile_count, count_before, "Deleting a pile did not lower the count")

	// Drifts spread only over weather exposed turfs.
	var/datum/outdoor_state/open_sky = SSoutdoor_effects.get_outdoor_state(SKY_VISIBLE, FALSE)
	for(var/turf/room_turf as anything in room_turfs)
		old_outdoor_states[room_turf] = room_turf.outdoor_effect
		room_turf.outdoor_effect = open_sky
	var/turf/center_turf = locate(first_turf.x + 2, first_turf.y + 2, first_turf.z)
	TEST_ASSERT(center_turf in room_turfs, "The test floor is too small for a drift")

	var/list/drift = effect.start_drift(center_turf)
	allocated += drift
	TEST_ASSERT(length(drift) > 1, "A drift on open floor made [length(drift)] pile")
	TEST_ASSERT_EQUAL(center_turf.snow?.bleed_layer, 2, "A storm drift does not start with a layer 2 pile")
	for(var/obj/structure/snow/drift_pile as anything in drift)
		var/touches = FALSE
		for(var/obj/structure/snow/other_pile as anything in drift)
			if(other_pile != drift_pile && get_dist(drift_pile, other_pile) == 1)
				touches = TRUE
				break
		TEST_ASSERT(touches, "A drift pile at [drift_pile.x],[drift_pile.y] touches no other pile of its drift")
	for(var/obj/structure/snow/drift_pile as anything in drift)
		qdel(drift_pile)

	SSParticleWeather.max_snow_piles = SSParticleWeather.snow_pile_count + 2
	drift = effect.start_drift(center_turf)
	allocated += drift
	TEST_ASSERT(length(drift) <= 2, "A drift made [length(drift)] piles with room for 2 under the cap")
	TEST_ASSERT(SSParticleWeather.snow_pile_count <= SSParticleWeather.max_snow_piles, "A drift exceeded the pile cap")
	SSParticleWeather.max_snow_piles = old_max_snow_piles
	for(var/obj/structure/snow/drift_pile as anything in drift)
		qdel(drift_pile)
