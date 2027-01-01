#!/usr/bin/env python3
"""The screenplay. Run it to write story/script.json, which the game, the voices and the faces all read.
Each line: id, who, direction for the performance, words. A line whose id is in no FACES set is heard, not seen."""
import json, os
CAST = {
 "poirix": ["Poirix", "A man in his late fifties. Deep, worn, quiet English voice, very close to the microphone, tired and tender, slow and exact"],
 "mara":   ["Mara Tull", "A woman in her late sixties. Low gravelly voice, dry Irish accent, unhurried, weathered by wind and smoke"],
 "finn":   ["Finn", "A man in his late twenties. Warm, quick, nervous voice, northern English accent, breath in it, a smile near the surface"],
 "vance":  ["Oriel Vance", "A woman in her late forties. Rich velvety low voice, amused and precise, London accent, takes her time"],
 "caul":   ["Brother Caul", "A man in his late seventies. Thin soft papery voice, gentle Scottish accent, kind, a little out of breath"],
 "bess":   ["Bess Orrin", "A woman in her fifties. Brisk rough cheerful voice, West Country accent, used to shouting over wind"],
 "hobb":   ["Corporal Hobb", "A man in his seventies. Gruff clipped old soldier's voice, Yorkshire accent, dry"],
 "ilka":   ["Ilka", "A woman in her early thirties. Soft hesitant voice, slight Eastern European accent, embarrassed to be asking"],
 "dunmore":["Harbourmaster Dunmore", "A big man in his forties. Booming harassed voice, Welsh accent, always late for something"],
 "keeper": ["The Tide Keeper", "An enormous old man. Extremely deep, slow, resonant voice, sleepy, wondering"],
 "heron":  ["The Heron", "A proud elderly woman. Hoarse, sharp, breathy, cold voice that softens"],
 "archivist":["The Archivist", "A very old person. Dry, careful, whispering, reverent voice, unused for years"],
}
L = []
def s(i, who, how, text, say=None): L.append(dict(id=i, who=who, how=how, text=text, **({"say": say} if say else {})))

# ---------------------------------------------------------------- Prologue. The book opens.
s("p1","poirix","hushed, beginning a story","Before there was a coast, there was a page.")
s("p2","poirix","dry, fond","I drew the rocks first. Then the water, to give them something to argue with.")
s("p3","poirix","warm, then trailing off","Then lamps, and boats, and people to wait for them. And for a while, I was happy.")
s("p4","poirix","low, ashamed","But I never finished. Not one thing. And a drawing left undone does not keep still.")
s("p5","poirix","gentle, urgent, waking someone","The sea is rubbing us out. So listen to me. You are lying on a beach, and there is a book on your chest. Open your eyes.")

# ---------------------------------------------------------------- One. The Broken Crossing.
s("f1","finn","relieved, laughing with shock","Oh, thank God. You're breathing. I'd already started deciding what to do with your boots.")
s("f2","finn","friendly, nerves showing","I'm Finn. I run the ferry. Ran the ferry. There's less sea between things than there used to be, and a lot more nothing.")
s("f3","finn","quiet, unsettled","See the crossing? Last night that was a bridge. Now it's a bridge with no middle. No wreck, no splinters. Just rubbed out.")
s("f4","finn","whispering, half afraid","Is that book yours? Because there's ink on the page, and I swear to you, it's moving.")
s("f_who","finn","kind, a bit worried","You don't know your own name? Right. Well. That's all right. I know some very nice people who don't know anything at all.")
s("f_where","finn","wry","The Broken Crossing. We're not good at names. We called it that before it broke.")
s("j1","poirix","close whisper, encouraging","Draw what is missing. Don't be neat. Be certain.")
s("f5","finn","breathless, delighted","You drew that. You drew that, and I'm standing on it!")
s("f6","finn","grinning, disbelieving","I was expecting a bridge. I want it known that I was expecting a bridge.")
s("f7","finn","calling after someone, warm","Go on ahead. Mara's up at the light. She'll be rude to you. It means she likes you.")
s("m1","mara","sizing someone up, dry","That's near enough. Let me look at you. Hm. Ink under the nails. So it's true, then.")
s("m2","mara","flat, holding something back","Mara Tull. Forty years I've kept this light. And last night the stair went. It didn't fall. It just went.")
s("m3","mara","lower, serious","The lamp's dead, and there's a thing out in that channel that only ever slept because of it.")
s("m4","mara","brisk, challenging","You get me a way up there, and I'll get it burning. I don't care what it looks like. I've climbed worse.")
s("m_book","mara","guarded","I've seen that book before. A man used to sit on that rock with it, all weathers. He'd draw all day and be sorry all night.")
s("m_fear","mara","blunt, honest","Afraid? Every night for forty years. You get up and light the lamp anyway. That's all the job is.")
s("m5","mara","shouting over wind, alarmed","No. No, that's not it. Look at it! It's got no eye! He never gave the poor thing an eye!")
s("j2","poirix","remorseful, close","The Tide Keeper. I began it the winter the harbour froze. It was meant to watch over the boats. I drew everything but the watching.")
s("j3","poirix","urgent whisper","It can't see you. It only hears. Get behind something. If there is nothing to get behind, draw it.")
s("j4","poirix","steady, coaching","Now. While it's still. Give it what I didn't.")
s("k1","keeper","waking, full of wonder","I see. I see the boats. I see you, little line.")
s("m6","mara","softly astonished, then a low laugh","Well, look at that. It's gone and sat down. Forty years I've been frightened of that thing, and it only wanted to do its job.")
s("m7","mara","practical, fond in spite of herself","There's a market across the water. Saltmarket. Ask for Oriel Vance. She deals in drawings. If anyone knows where he ran to, it's her. Mind your purse.")

# ---------------------------------------------------------------- Two. Saltmarket.
s("v1","vance","amused, savouring it","Don't tell me. Salt in the hair, ink on the cuff, and that book. Do you know, I have waited eleven years for somebody to walk in with that book.")
s("v2","vance","smooth, a practised line","Oriel Vance. I sell drawings. Which is to say, I sell people what they're missing.")
s("v3","vance","playful, then serious","I know where your Poirix went. Naturally, it'll cost you. Sixty crowns, and the sea gate opens.")
s("v4","vance","quieter, meaning it","Here's the trade. People here have lost things to the white. Find out what. Draw it. Then let it go. That last part's the trick.")
s("v_him","vance","careful, a little sad","I bought his first drawing. A pear. He asked for it back the next morning. Said the stalk was wrong.")
s("v_fair","vance","laughing","Fair? Darling, it's a market. But yes. I have never once cheated an artist. It's far easier to cheat a buyer.")
s("v5","vance","inviting","Or draw something just for me. Anything at all. I'll tell you honestly what it's worth.")
s("v6","vance","soft, perceptive","You've sold four drawings, and you looked ill every single time. Good. A drawing isn't finished until it leaves the book.")
s("v7","vance","brisk again, handing something over","He's past the Long Gale, in the drowned library, with the monk. He left this when he ran. Heavy ink. It'll hold a body up in the air. Don't ask how I tested it.")
s("v_good","vance","genuinely impressed","Oh, that's good. No, don't explain it. You'll only make it cheaper.")
s("v_ok","vance","fair, businesslike","Honest work. I can sell honest work.")
s("v_poor","vance","kind but amused","Well. It has courage. I'll give you a little something for the courage.")
s("v_again","vance","teasing","Another one? You'll flood the market, and it's barely above water as it is.")
s("b1","bess","chatty, putting a brave face on it","I turned round to trim my lamp, and there was a lamp-shaped bit of nothing. I've been mending nets in the dark ever since. You should see the nets.")
s("b2","bess","thrilled, laughing","Oh, look at that! It's warm! You clever thing, it's actually warm!")
s("h1","hobb","deadpan","Three weeks it's rained through my roof. I don't want a roof. I've had roofs. I want to stand in the rain and not be bothered by it.")
s("h2","hobb","gruff, moved, hiding it","Hm. That'll do. That'll do very well. Go away, please, I've something in my eye.")
s("i1","ilka","shy, embarrassed","It's silly. There was something that slept on my bed. Small and warm, and very rude. I can't remember its name. But I still leave the window open.")
s("i2","ilka","overcome, whispering","Oh. Oh, there you are. There you are, you terrible animal.")
s("d1","dunmore","harassed, booming","I've a sea gate, a lock on the gate, and nothing whatsoever to put in the lock! Do you know how many people have told me to push it?")
s("d2","dunmore","triumphant","It turns! Ha! Eleven days! Somebody write that down, it turns!")
s("wrong1","bess","confused, kind","That's lovely, that is. I've no idea what it's for. But it's lovely.")
s("wrong2","hobb","bone dry","No. Thank you. No.")
s("wrong3","ilka","gentle","It's beautiful. But I don't think that would sleep on my bed.")
s("wrong4","dunmore","baffled","And what am I meant to do with that? Reason with the lock?")

# ---------------------------------------------------------------- Three. The Long Gale.
s("j5","poirix","rueful, over wind","I drew this wind in a temper. You'll have to be cleverer than it is.")
s("j6","poirix","warm, teaching","There's no one right way across. There never was. Think of anything that has ever left the ground.")
s("j7","poirix","quiet pride","Oh, that's good. I'd never have thought of that.")
s("j8","poirix","ashamed, remembering","The Heron. I gave it one wing, and then somebody knocked at the door.")
s("r1","heron","bitter, hoarse, furious","He left me on this rock with half a sky. Come closer, scribbler. Come and see what half a sky does.")
s("j9","poirix","urgent whisper","It draws breath before it strikes. When the wind drops, that's your moment.")
s("r2","heron","shaken, softening","That is not the wing he promised me. It's crooked. It's strong.")
s("r3","heron","regal, almost tender","Climb on. I've waited thirty years to leave this rock. I'll not do it alone.")

# ---------------------------------------------------------------- Four. The Drowned Library.
s("c1","caul","gently warning","Careful. The third step isn't there. I count them every night. There were nine on Sunday.")
s("c2","caul","serene, with humour","I'm Caul. I kept his books. I can't see what the white has taken, so as far as I'm concerned, I still have all of it. It's a great advantage.")
s("c3","caul","lowering his voice","He's at the bottom, among the pages he was ashamed of. But the Archivist won't let you by. It was drawn to remember everything, and he never gave it a mouth to say so.")
s("c_dark","caul","kind, amused","The dark? Oh, you get used to it. You bring your own light, or you borrow someone else's. That's most of life, I find.")
s("c_why","caul","thoughtful, sad","Why did he stop? He had a perfect picture in his head, and a hand that could only draw what hands can draw. He never forgave the hand.")
s("j10","poirix","very low, tense","Make a light. The floor is only there when someone's looking at it.")
s("j11","poirix","hushed, guilty","It has kept every page I tore out. It isn't angry with you. It has been trying to tell me something for twenty years.")
s("a1","archivist","first words in years, trembling","At last. At last. He is not lost. He is hiding. Behind the last page.")
s("a2","archivist","wry, whispering","And he owes me four hundred and twelve apologies. I have them in order.")
s("c4","caul","moved, quiet","Is that its voice? Oh. Oh, that's lovely. I'd always wondered.")

# ---------------------------------------------------------------- Five. The Last Page.
s("x1","poirix","tired, wry, looking up","You shouldn't have come. I say that with affection.")
s("x2","poirix","bitter at himself, precise","They were all wrong, you know. I could see it in my head, perfect. And then my hand would make this smaller thing.")
s("x3","poirix","reasonable, frightening in its calm","So I stopped. And then I thought, it would be kinder to rub it out. Kinder than leaving it half alive.")
s("x4","poirix","barely holding together","You were the last thing I drew. The only one I ever finished. I was so frightened, I left before you woke.")
s("x5","poirix","afraid, voice rising","It's too late. I can't stop it now. I only know how to rub things out!")
s("k2","keeper","vast, calm, arriving","Little line. I see you. Draw.")
s("r4","heron","fierce, joyful","Did you think I'd let you have the last sky to yourself? Draw!")
s("a3","archivist","strong now, ringing","I remember everything. Even this. Especially this. Draw.")
s("x6","poirix","small, after a storm, honest","There's one page left. I've been afraid of it for twenty years. What would you put on it?")
s("j12","poirix","hushed","Anything. It doesn't have to be right.")
s("x7","poirix","a surprised, wet laugh","It's crooked. Oh, it's crooked, and I love it.")
s("x8","poirix","disbelieving, small","You're giving it to me? You'd let it go?")
s("x9","poirix","at peace, warm","Then it's finished. So that's what it feels like.")
s("x10","poirix","accepting, a little proud","Keep it, then. Keep the book. But promise me something. Let some of them go.")
s("e1","mara","content, dry, by a fire","The stair came back on the Tuesday. It creaks now. It never used to creak. I like it better.")
s("e2","vance","smiling, reflective","He comes to market Thursdays. Draws pears, mostly. Sells every one of them. Terrible stalks.")
s("e3","finn","happy, a yarn he loves telling","And me? I run the ferry. There's plenty of sea again. And if you look just past the point, there's a bit that wasn't there before. That bit's yours.")

FACES = {"finn","mara","vance","caul","bess","hobb","ilka","dunmore"}
SEEN = [l["id"] for l in L if l["who"] in FACES and l["id"] not in ("e1","e2","e3","f7","m5")] + ["x1","x2","x3","x4","x5","x6","x7","x8","x9","x10"]
# What Oriel Vance calls the thing you have just drawn for her.
NOUNS = json.load(open(os.path.join(os.path.dirname(__file__), "nouns.json")))
for k, say in NOUNS.items(): s("n_"+k.replace(" ","_"), "vance", "appraising, naming what she sees", say)

if __name__ == "__main__":
    out = {"cast": {k: {"name": v[0], "voice": v[1]} for k, v in CAST.items()}, "lines": {l["id"]: l for l in L}, "seen": SEEN}
    p = os.path.join(os.path.dirname(__file__), "..", "story", "script.json")
    json.dump(out, open(p, "w"), indent=1, ensure_ascii=False)
    w = sum(len(l["text"].split()) for l in L); print(len(L), "lines", w, "words, about", round(w/2.4/60, 1), "min;", len(SEEN), "seen")
