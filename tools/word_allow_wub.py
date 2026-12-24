"""Wuber's cases for tools/word_allow.py (split for size). Same shape and reasons: see that file."""

ALLOW_WUB = {
    ("Wuber", "7c94b390", "замовити"): ("SENSE", "the button that orders a ride, not an object you read («Книга»)"),
    ("Wuber", "0ae57a0d", "на місці"): ("SENSE", "the rider has arrived, not a count of catches"),
    ("Wuber", "10616b0d", "без руху"): ("SENSE", "a motion level of the window's effects, not a player who stands"),
    ("Wuber", "d41bae96", "дослідник"): ("SENSE", "a prize for a rider who sees many places; the glossary's word is a guide"),
    ("Wuber", "003c043a", "чутки"): ("SENSE", "what was overheard in public chat, not an NPC's gossip dialog"),
    ("Wuber", "0b885ec4", "запитати"): ("SENSE", "the big button's words before a name (ask that player), not the «ask each time» choice"),
    ("Wuber", "0b8872c8", "під вікно"): ("SENSE", "a button that sizes the big button by the game window, not fitting a list into view"),
    ("Wuber", "0b889c4f", "оплата"): ("SENSE", "the name of a step on the ride's progress strip, not the Pay button"),
    ("Wuber", "0b88a991", "задати"): ("SENSE", "a button that assigns a key (a verb), not a set of gear"),
    ("Wuber", "0dce646a", "повз"): ("SENSE", "a tap that did not hit the creature, not something that was left out"),
    ("Wuber", "0fdcae5d", "легкі"): ("SENSE", "a level of the window's effects (few of them), not a light colour"),
    ("Wuber", "196fcc82", "пасажиру"): ("SENSE", "the settings section for the rider, not the riding skill"),
    ("Wuber", "7c96cb67", "гаразд"): ("SENSE", "the answer «all right», not a thin line"),
    ("Wuber", "32ad7daf", "на лінії: %s"): ("SENSE", "hours a driver has spent taking riders, not a count of opened things"),
    ("Wuber", "70e2456f", "на лінії %s"): ("SENSE", "hours a driver has spent taking riders, not the act of opening something"),
    ("Wuber", "92dbe118", "показати"): ("SENSE", "a button that shows the thing on screen, not the choice «show: me»"),
    ("Wuber", "8bc8a057", "надсилається: %s"): ("SENSE", "when a message goes out (a rule), not a thing already sent"),
    ("Wuber", "e2e2d371", "спершу введіть ім'я"): ("SENSE", "a player's name, not the name of a thing"),
    ("Wuber", "e9a8dcd7", "пошук за іменем"): ("SENSE", "search players by their names, not quests by their titles"),
    ("Wuber", "87ee594c", "%s у зоні: %s"): ("SENSE", "a player and the zone they are in, not a time left"),
    # FORM: another grammar form
    ("Wuber", "5171fb34", "прийняти виклик"): ("FORM", "perfective: a button pressed once, not a setting that keeps accepting"),
    ("Wuber", "9db5c36e", "підібрати"): ("FORM", "infinitive: a button, not the arrow's imperative"),
    ("Wuber", "81391fbb", "борг: %s"): ("FORM", "the noun, so that no player's gender shows («Винен» does)"),
    # SHORT: the other word does not fit
    ("Wuber", "b527e464", "запитати ще"): ("SHORT", "«Попросити знову» is 15 letters, the button holds 14"),
    # other modules' cases that Wuber's arrival brought up
    ("ForeverQuestPins", "0b889d4c", "позначка"): ("SENSE", "a map pin (a noun), not the button that pins a thing in place"),
    ("LeatrixSounds", "0f173ebd", "тривога"): ("SENSE", "an alarm sound, not a notice"),
    ("Mastercraft", "106f8600", "кому: %s"): ("SENSE", "whom a thing goes to (a person), not a place to travel to"),
}
