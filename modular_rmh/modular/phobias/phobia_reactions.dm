// Phobia reactions: what a frightened character does. Each phobia picks its own set.

/// Reaction id = reaction, in display order.
GLOBAL_LIST_INIT(phobia_reactions, init_phobia_reactions())

/// Standard emotes a phobia may play, in display order.
GLOBAL_LIST_INIT(phobia_emote_keys, list(
	"shiver",
	"tremble",
	"whimper",
	"cry",
	"scream",
	"gasp",
	"groan",
	"grimace",
	"pale",
	"twitch",
	"mumble",
	"sway",
))

/proc/init_phobia_reactions()
	var/list/reactions = list()
	for(var/datum/phobia_reaction/reaction_type as anything in subtypesof(/datum/phobia_reaction))
		if(IS_ABSTRACT(reaction_type))
			continue
		var/datum/phobia_reaction/reaction = new reaction_type()
		reactions[reaction.id] = reaction
	return reactions

/// Shows [text] as [owner]'s own emote, the same as typing it with "me". Runs the emote datum
/// directly: mob/emote() would also clear a manual AFK flag and skip the line during the emote cooldown.
/proc/phobia_emote(mob/living/carbon/human/owner, text)
	var/datum/emote/living/custom/custom_emote = locate() in GLOB.emote_list["me"]
	custom_emote?.run_emote(owner, trim(copytext_char(sanitize(text), 1, MAX_MESSAGE_LEN)), EMOTE_VISIBLE, TRUE)

/// Drops what [owner] holds in the active hand. Returns the item or null.
/proc/phobia_drop_held(mob/living/carbon/human/owner)
	var/obj/item/held = owner.get_active_held_item()
	if(held && owner.dropItemToGround(held))
		return held
	return null

/datum/phobia_reaction
	abstract_type = /datum/phobia_reaction
	var/id
	var/name
	var/desc
	/// PHOBIA_TRIGGER_* flags this reaction may answer to.
	var/allowed_triggers = PHOBIA_TRIGGER_ALL
	/// Flags set when the reaction is switched on in one click.
	var/default_triggers = PHOBIA_TRIGGER_SIGHT | PHOBIA_TRIGGER_EXAMINE
	/// Own repeat delay. The phobia's delay applies when it is longer.
	var/min_cooldown = 0
	/// Runs on every examine, ignoring the delays. Only for reactions that cost nothing.
	var/free_on_examine = FALSE
	/// Stuns, knocks down or knocks out: shares the holder's lock with every such reaction.
	var/hard_cc = FALSE
	/// PHOBIA_SEVERITY_*: how much the reaction hinders, for the phobia's quirk points.
	var/severity = PHOBIA_SEVERITY_FLAVOUR

/// Does the reaction. [reason] is what scared [owner]: a thing in view, a turf, or null.
/datum/phobia_reaction/proc/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	return

/datum/phobia_reaction/close_eyes
	id = "close_eyes"
	severity = PHOBIA_SEVERITY_MILD
	name = "Close eyes"
	desc = "Squeezes their eyes shut. You open them again yourself."
	min_cooldown = 20 SECONDS
	free_on_examine = TRUE

/datum/phobia_reaction/close_eyes/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	if(owner.eyesclosed)
		return
	phobia_emote(owner, "squeezes [owner.p_their()] eyes shut.")
	owner.set_eyes_closed(TRUE)

/datum/phobia_reaction/avert_gaze
	id = "avert_gaze"
	name = "Avert gaze"
	desc = "On examine, looks away and turns their back to it."
	allowed_triggers = PHOBIA_TRIGGER_EXAMINE
	default_triggers = PHOBIA_TRIGGER_EXAMINE
	free_on_examine = TRUE

/datum/phobia_reaction/avert_gaze/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	if(!reason)
		return
	phobia_emote(owner, "averts [owner.p_their()] gaze from \the [reason].")
	var/away = get_dir(owner, reason)
	if(away)
		// Examining turns the owner toward the target right after this signal, so turn away a tick later.
		addtimer(CALLBACK(owner, TYPE_PROC_REF(/atom, setDir), turn(away, 180)), 1)

/datum/phobia_reaction/shiver
	id = "shiver"
	name = "Shiver"
	desc = "Shivers and trembles for a few seconds."
	min_cooldown = 10 SECONDS
	free_on_examine = TRUE

/datum/phobia_reaction/shiver/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	owner.emote("shiver", forced = TRUE)
	owner.set_jitter_if_lower(6 SECONDS)

/datum/phobia_reaction/stutter
	id = "stutter"
	name = "Stutter"
	desc = "Stumbles over words for a while."
	default_triggers = PHOBIA_TRIGGER_SIGHT | PHOBIA_TRIGGER_HEARING
	free_on_examine = TRUE

/datum/phobia_reaction/stutter/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	if(owner.stuttering < 8)
		to_chat(owner, span_warning("My tongue trips over itself."))
	owner.stuttering = max(owner.stuttering, 8)

/datum/phobia_reaction/stumble
	id = "stumble"
	severity = PHOBIA_SEVERITY_MILD
	name = "Stop running"
	desc = "Stops running."
	free_on_examine = TRUE

/datum/phobia_reaction/stumble/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	if(owner.m_intent != MOVE_INTENT_RUN)
		return
	owner.toggle_rogmove_intent(MOVE_INTENT_WALK)
	phobia_emote(owner, "stumbles and loses [owner.p_their()] stride.")

/datum/phobia_reaction/nervous_thoughts
	id = "nervous_thoughts"
	name = "Nervous thoughts"
	desc = "Anxious thoughts and a pounding heartbeat only you notice."
	default_triggers = PHOBIA_TRIGGER_ALL
	free_on_examine = TRUE

/datum/phobia_reaction/nervous_thoughts/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	var/static/list/thoughts = list(
		"What if it comes closer?",
		"I have to get away from here.",
		"Breathe. Just breathe.",
		"Not again. Please, not again.",
		"Nobody else seems afraid. Why am I?",
		"My heart won't stop pounding.",
	)
	to_chat(owner, span_warning("<i>[pick(thoughts)]</i>"))
	owner.playsound_local(owner, 'modular_rmh/sound/effects/heartbeat.ogg', 60, FALSE)

/datum/phobia_reaction/dry_mouth
	id = "dry_mouth"
	severity = PHOBIA_SEVERITY_MILD
	name = "Dry mouth"
	desc = "Sudden thirst. At most once every 5 minutes."
	min_cooldown = 5 MINUTES

/datum/phobia_reaction/dry_mouth/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	to_chat(owner, span_warning("My mouth goes dry as sand."))
	owner.adjust_hydration(-150)

/datum/phobia_reaction/hunger
	id = "hunger"
	severity = PHOBIA_SEVERITY_MILD
	name = "Hunger pangs"
	desc = "Sudden hunger. At most once every 5 minutes."
	min_cooldown = 5 MINUTES

/datum/phobia_reaction/hunger/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	to_chat(owner, span_warning("My stomach twists and growls."))
	playsound(owner, pick('sound/vo/hungry1.ogg', 'sound/vo/hungry2.ogg', 'sound/vo/hungry3.ogg'), 60, TRUE, -1)
	owner.adjust_nutrition(-150)

/datum/phobia_reaction/fatigue
	id = "fatigue"
	severity = PHOBIA_SEVERITY_MILD
	name = "Sudden fatigue"
	desc = "Spends energy, never below a third. At most once every 5 minutes."
	min_cooldown = 5 MINUTES

/datum/phobia_reaction/fatigue/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	to_chat(owner, span_warning("A heavy weariness settles over me."))
	var/drain = min(150, owner.energy - owner.max_energy / 3)
	if(drain > 0)
		owner.adjust_energy(-drain)

/datum/phobia_reaction/breathless
	id = "breathless"
	severity = PHOBIA_SEVERITY_MILD
	name = "Breathlessness"
	desc = "Gasps for breath and loses stamina, never to collapse. At most once every 90 seconds."
	min_cooldown = 90 SECONDS

/datum/phobia_reaction/breathless/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	owner.emote("gasp", forced = TRUE)
	// Stamina counts up toward exhaustion; stopping well short of the cap avoids the collapse at full.
	var/added = min(owner.maximum_stamina * 0.4, owner.maximum_stamina * 0.8 - owner.stamina)
	if(added > 0)
		owner.adjust_stamina(added)

/datum/phobia_reaction/panic
	id = "panic"
	severity = PHOBIA_SEVERITY_STRONG
	name = "Panic"
	desc = "Leaves combat stance, may drop the held item, breaks a spell being prepared. At most once a minute."
	min_cooldown = 60 SECONDS

/datum/phobia_reaction/panic/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	phobia_emote(owner, "panics!")
	if(owner.cmode)
		owner.toggle_cmode()
	for(var/datum/action/cooldown/spell/spell in owner.actions)
		if(spell.currently_charging)
			spell.cancel_casting()
			to_chat(owner, span_warning("My focus shatters and the spell slips away!"))
	if(prob(30))
		var/obj/item/dropped = phobia_drop_held(owner)
		if(dropped)
			phobia_emote(owner, "drops \the [dropped]!")

/datum/phobia_reaction/legs_buckle
	id = "legs_buckle"
	severity = PHOBIA_SEVERITY_MILD
	name = "Legs buckle"
	desc = "Walks unsteadily for a few seconds. At most once a minute."
	min_cooldown = 60 SECONDS

/datum/phobia_reaction/legs_buckle/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	phobia_emote(owner, "sways as [owner.p_their()] legs buckle.")
	owner.adjust_confusion_up_to(6 SECONDS, 12 SECONDS)
	owner.apply_status_effect(/datum/status_effect/phobia_weak_knees)

/// Only shows the alert while Legs buckle lasts; the confusion does the stumbling.
/datum/status_effect/phobia_weak_knees
	id = "phobia_weak_knees"
	duration = 6 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	tick_interval = STATUS_EFFECT_NO_TICK
	alert_type = /atom/movable/screen/alert/status_effect/phobia_weak_knees

/atom/movable/screen/alert/status_effect/phobia_weak_knees
	name = "Weak Knees"
	desc = "Fear has turned my legs to jelly."
	icon_state = "drunk"

/datum/phobia_reaction/sweaty_palms
	id = "sweaty_palms"
	severity = PHOBIA_SEVERITY_MILD
	name = "Sweaty palms"
	desc = "Actions take longer for 20 seconds, may drop the held item. At most once every 90 seconds."
	min_cooldown = 90 SECONDS

/datum/phobia_reaction/sweaty_palms/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	to_chat(owner, span_warning("My palms are slick with sweat."))
	holder.start_sweating(20 SECONDS)
	if(prob(25))
		var/obj/item/dropped = phobia_drop_held(owner)
		if(dropped)
			phobia_emote(owner, "fumbles \the [dropped] with sweaty hands.")

/datum/phobia_reaction/hesitation
	id = "hesitation"
	severity = PHOBIA_SEVERITY_MILD
	name = "Hesitation"
	desc = "Slows down for a few seconds and may interrupt the current action. At most once a minute."
	min_cooldown = 60 SECONDS

/datum/phobia_reaction/hesitation/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	to_chat(owner, span_warning("I hesitate, unsure of every step."))
	holder.start_hesitating(6 SECONDS)
	if(LAZYLEN(owner.do_afters) && prob(50))
		// do_after() stops at its next check once its interaction key is gone.
		owner.do_afters = null
		phobia_emote(owner, "stops what [owner.p_theyre()] doing, hesitating.")

/datum/phobia_reaction/stupor
	id = "stupor"
	severity = PHOBIA_SEVERITY_STRONG
	name = "Stupor"
	desc = "Freezes in place for 3 seconds."
	min_cooldown = 60 SECONDS
	hard_cc = TRUE

/datum/phobia_reaction/stupor/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	phobia_emote(owner, "freezes in place.")
	owner.Immobilize(3 SECONDS)

/datum/phobia_reaction/faint
	id = "faint"
	severity = PHOBIA_SEVERITY_SEVERE
	name = "Faint"
	desc = "Passes out for 8 seconds. At most once every 5 minutes."
	min_cooldown = 5 MINUTES
	hard_cc = TRUE

/datum/phobia_reaction/faint/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	phobia_emote(owner, "faints!")
	owner.Unconscious(8 SECONDS)

/datum/phobia_reaction/panic_yield
	id = "panic_yield"
	severity = PHOBIA_SEVERITY_SEVERE
	name = "Panic yield"
	desc = "Drops the held item, raises their hands and falls for 4 seconds, cannot attack for 8 seconds. At most once every 3 minutes."
	min_cooldown = 3 MINUTES
	hard_cc = TRUE

/datum/phobia_reaction/panic_yield/react(mob/living/carbon/human/owner, atom/reason, datum/component/phobia_holder/holder)
	phobia_emote(owner, "throws up [owner.p_their()] hands and cowers in terror!")
	phobia_drop_held(owner)
	if(owner.cmode)
		owner.toggle_cmode()
	owner.show_surrender_flag()
	owner.Knockdown(4 SECONDS)
	holder.start_cowering(8 SECONDS)
