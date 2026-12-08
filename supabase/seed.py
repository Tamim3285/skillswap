# Creates demo students + sample requests/chats through the public API.
# Run once on an empty project:  python supabase/seed.py   (all passwords: 123456)
import json, sys, urllib.request, urllib.error

URL = "https://nzudfkphasjofamdzlkf.supabase.co"
KEY = "sb_publishable_by4-c3T-E1HZC9TIRojTTg_wRbLz5ng"
PW = "123456"

USERS = [
    ("tamim@gmail.com", "Tamim", "Computer Science", "CS student. Happy to help with code!",
     ["Python", "Flutter"], ["Graphic Design", "Korean", "Public Speaking"]),
    ("minji@gmail.com", "Minji Kim", "Visual Design", "I love posters, logos and Figma.",
     ["Graphic Design", "Photography"], ["Python", "Excel"]),
    ("junho@gmail.com", "Junho Park", "Korean Language", "Native Korean speaker, guitar on weekends.",
     ["Korean", "Guitar"], ["Flutter", "Video Editing"]),
    ("sara@gmail.com", "Sara Ahmed", "Business", "Spreadsheets and presentations are my thing.",
     ["Excel", "Public Speaking"], ["Python", "Photography"]),
    ("david@gmail.com", "David Lee", "Music", "Guitarist and YouTube video editor.",
     ["Guitar", "Video Editing"], ["Web Development", "Korean"]),
    ("emma@gmail.com", "Emma Choi", "English Literature", "Writing tutor, learning to code.",
     ["English", "Writing"], ["Data Structures", "Graphic Design"]),
]


def call(method, path, body=None, token=None, prefer=None):
    req = urllib.request.Request(URL + path, method=method,
                                 data=None if body is None else json.dumps(body).encode())
    req.add_header("apikey", KEY)
    req.add_header("Content-Type", "application/json")
    req.add_header("Authorization", "Bearer " + (token or KEY))
    if prefer:
        req.add_header("Prefer", prefer)
    try:
        with urllib.request.urlopen(req) as r:
            txt = r.read().decode()
            return json.loads(txt) if txt else None
    except urllib.error.HTTPError as e:
        sys.exit(f"{method} {path} -> {e.code}: {e.read().decode()}")


S = {}  # email -> (uid, token, name)
for email, name, dept, bio, teach, learn in USERS:
    res = call("POST", "/auth/v1/signup", {"email": email, "password": PW, "data": {"name": name}})
    tok, uid = res["access_token"], res["user"]["id"]
    call("PATCH", f"/rest/v1/profiles?id=eq.{uid}",
         {"name": name, "department": dept, "bio": bio, "teach_skills": teach, "learn_skills": learn},
         token=tok)
    S[email] = (uid, tok, name)
    print("user", email)


def request(frm, to, offer, want, msg):
    f, t = S[frm], S[to]
    row = call("POST", "/rest/v1/requests",
               {"from_id": f[0], "from_name": f[2], "to_id": t[0], "to_name": t[2],
                "offer_skill": offer, "want_skill": want, "message": msg},
               token=f[1], prefer="return=representation")[0]
    print("request", frm, "->", to)
    return row["id"]


def accept(to, rid):
    return call("POST", "/rest/v1/rpc/accept_request", {"p_request_id": rid}, token=S[to][1])


def say(who, chat, text):
    call("POST", "/rest/v1/messages", {"chat_id": chat, "sender_id": S[who][0], "text": text}, token=S[who][1])


# Tamim <-> Minji: accepted, with a conversation
r = request("minji@gmail.com", "tamim@gmail.com", "Graphic Design", "Python",
            "Hi Tamim! I can teach you Figma basics if you help me with Python.")
c = accept("tamim@gmail.com", r)
say("minji@gmail.com", c, "Thanks for accepting! When are you free?")
say("tamim@gmail.com", c, "How about Thursday 6pm at the library?")
say("minji@gmail.com", c, "Perfect, I'll bring my laptop with Figma installed.")

# Junho -> Tamim: pending (shows in Tamim's Received tab)
request("junho@gmail.com", "tamim@gmail.com", "Korean", "Flutter",
        "I'd love to build an app. I can help with Korean conversation!")

# Tamim -> Sara: pending (shows in Tamim's Sent tab)
request("tamim@gmail.com", "sara@gmail.com", "Python", "Public Speaking",
        "I have a presentation next month, could you help me practise?")

# Sara <-> Minji: accepted, short chat
r = request("sara@gmail.com", "minji@gmail.com", "Excel", "Photography", "Excel for photo tips?")
c = accept("minji@gmail.com", r)
say("sara@gmail.com", c, "Can we meet at the student center?")

# David -> Junho: pending
request("david@gmail.com", "junho@gmail.com", "Video Editing", "Korean", "Video editing for Korean lessons?")
print("done")
