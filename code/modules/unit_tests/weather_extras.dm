/// Every weather has a forecast tag and a texture state that exists, and a weather replaced by a forced one cannot end its successor.
/datum/unit_test/weather_extras
	/// Parents that only hold shared settings and never run on their own.
	var/list/abstract_weathers = list(
		/datum/particle_weather/rain,
		/datum/particle_weather/dust,
	)

/datum/unit_test/weather_extras/Destroy()
	SSParticleWeather.end_current_weather()
	return ..()

/datum/unit_test/weather_extras/Run()
	for(var/datum/particle_weather/weather_type as anything in subtypesof(/datum/particle_weather))
		if(weather_type in abstract_weathers)
			continue
		if(!initial(weather_type.forecast_tag))
			TEST_FAIL("[weather_type] has no forecast_tag")
		var/icon_state = initial(weather_type.weather_icon_state)
		if(!icon_state)
			TEST_FAIL("[weather_type] has no weather_icon_state")
			continue
		if(!icon_exists(initial(weather_type.weather_icon), icon_state))
			TEST_FAIL("[weather_type] uses state [icon_state], which is missing from [initial(weather_type.weather_icon)]")

	SSParticleWeather.end_current_weather()
	SSParticleWeather.run_weather(/datum/particle_weather/fireflies, TRUE)
	var/datum/particle_weather/replaced = SSParticleWeather.runningWeather
	TEST_ASSERT(istype(replaced, /datum/particle_weather/fireflies), "A forced weather did not become the running weather")
	SSParticleWeather.run_weather(/datum/particle_weather/rain/rain_gentle, TRUE)
	var/datum/particle_weather/successor = SSParticleWeather.runningWeather
	TEST_ASSERT(istype(successor, /datum/particle_weather/rain/rain_gentle), "The second forced weather did not replace the first")
	TEST_ASSERT(QDELETED(replaced), "The replaced weather was not deleted")
	TEST_ASSERT(!length(replaced.active_timers), "The replaced weather kept pending timers")

	// What its stale timers would call.
	replaced.ChangeSeverity()
	replaced.wind_down()
	replaced.end()
	TEST_ASSERT_EQUAL(SSParticleWeather.runningWeather, successor, "The replaced weather ended its successor")
	TEST_ASSERT(successor.running, "The successor stopped running after the replaced weather's timers fired")
	TEST_ASSERT(successor.severity > 0, "The replaced weather wound its successor down")
