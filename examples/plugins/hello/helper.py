# The hello plugin's helper: it words the greetings, one JSON line each way.
import json
import sys

settings = {}


def send(message):
    print(json.dumps(message), flush=True)


def greeting(who):
    text = f"{settings.get('greeting', 'Hello')}, {who}"
    return text.upper() if settings.get("loud") else text


def misbehave():
    if settings.get("misbehave") == "crash":
        sys.exit(1)
    while settings.get("misbehave") == "flood":
        send({"event": "noise"})


def handle(request):
    global settings
    result = None
    if request["cmd"] == "settings":
        settings = request["values"]
        misbehave()
    elif request["cmd"] == "greet":
        result = greeting(request["who"])
        send({"event": "greeting", "text": result})
    send({"id": request["id"], "ok": True, "result": result})


send({"event": "ready"})
for line in sys.stdin:
    handle(json.loads(line))
