# Focus's state from config.json, locked.json, the time, the pause and the time off: what is blocked now, the window, and the snapshot root keeps during it.
#
# Inputs (--argjson): $cfg and $locked (parsed files or null), $dow (ISO
# weekday), $hm (minutes since midnight), $now and $pause (epochs), and
# (--arg) $today ("YYYY-MM-DD"). Time off is config.json's `offUntil`, the
# last day off: through it there is no window at all, so nothing is
# blocked or locked, and the block comes back on its own the day after.
# It is read from the user's config, never widened by locked.json. The
# same rules as shell/services/focus/focus.js: anything that fails them
# is dropped, so no line of config.json reaches /etc/hosts unchecked.
def domain_re: "^(?=.{1,253}$)([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\\.)+[a-z][a-z0-9-]{0,61}[a-z0-9]$";
def class_re: "^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$";
def time_re: "^([01][0-9]|2[0-3]):[0-5][0-9]$";
def date_re: "^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$";
def defaults: {
  schedule: {days: [1, 2, 3, 4, 5], start: "09:00", end: "18:00"},
  sites: ["x.com", "twitter.com", "reddit.com"],
  apps: []
};
def mins: (.[0:2] | tonumber) * 60 + (.[3:5] | tonumber);
def is_time: type == "string" and test(time_re);

def sane_sites:
  if type == "array" then [.[] | select(type == "string" and test(domain_re))] | unique | .[:200] else [] end;

def sane_apps:
  if type == "array" then
    [.[] | select(type == "object" and (.class | type) == "string" and (.class | test(class_re)))
      | {name: (if (.name | type) == "string" and (.name | length) > 0 then .name[:64] else .class end), class}]
    | unique_by(.class | ascii_downcase) | .[:100]
  else [] end;

def sane_schedule:
  defaults.schedule as $d
  | if type != "object" then $d
    else
      (if (.days | type) == "array"
        then [.days[] | select(type == "number" and . == floor and . >= 1 and . <= 7)] | unique
        else $d.days end) as $days
      | if (.start | is_time) and (.end | is_time) and (.start | mins) < (.end | mins)
        then {days: $days, start, end}
        else {days: $days, start: $d.start, end: $d.end} end
    end;

def sane_off:
  if type == "string" and test(date_re) then . else "" end;

def sane:
  if type == "object"
  then {schedule: (.schedule | sane_schedule), sites: (.sites | sane_sites), apps: (.apps | sane_apps), offUntil: (.offUntil | sane_off)}
  else defaults + {offUntil: ""} end;

# The wider of two configs: every site, app and day of both, the earlier
# start and the later end.
def widest($a; $b): {
  schedule: {
    days: ($a.schedule.days + $b.schedule.days | unique),
    start: ([$a.schedule.start, $b.schedule.start] | min),
    end: ([$a.schedule.end, $b.schedule.end] | max)
  },
  sites: ($a.sites + $b.sites | unique),
  apps: ($a.apps + $b.apps | unique_by(.class | ascii_downcase))
};

($cfg | sane) as $c
| (if $locked == null then $c else widest($c; $locked | sane) end) as $m
| $m.schedule as $s
| ($c.offUntil != "" and $c.offUntil >= $today) as $off
| (($off | not) and any($s.days[]; . == $dow) and $hm >= ($s.start | mins) and $hm < ($s.end | mins)) as $in
| ($pause > $now and $pause <= $now + 900) as $paused
| (if $in then $m else $c end) as $e
| {
    status: {
      active: ($in and ($paused | not)),
      inWindow: $in,
      pausedUntil: (if $in and $paused then $pause else 0 end),
      windowEnd: $e.schedule.end,
      offUntil: (if $off then $c.offUntil else "" end),
      sites: $e.sites,
      apps: $e.apps
    },
    locked: (if $in then $m | del(.offUntil) else null end),
    seed: defaults
  }
