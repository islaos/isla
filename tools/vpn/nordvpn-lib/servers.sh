#!/usr/bin/env bash
# The fake nordvpn's countries: the table, a field of an entry and the id a country argument names. Sourced by fake-nordvpn.sh.

# id -> "host code|server number|city|IP|display name".
declare -A servers=(
    [Argentina]="ar|12|Buenos Aires|149.102.242.7|Argentina"
    [Australia]="au|603|Sydney|103.137.12.44|Australia"
    [Austria]="at|88|Vienna|37.120.212.19|Austria"
    [Belgium]="be|190|Brussels|185.210.217.83|Belgium"
    [Bosnia_And_Herzegovina]="ba|4|Sarajevo|185.212.111.6|Bosnia and Herzegovina"
    [Brazil]="br|45|Sao Paulo|185.153.176.12|Brazil"
    [Canada]="ca|1572|Toronto|149.88.97.31|Canada"
    [Chile]="cl|21|Santiago|149.88.104.12|Chile"
    [Denmark]="dk|152|Copenhagen|37.120.194.40|Denmark"
    [Finland]="fi|190|Helsinki|196.244.192.51|Finland"
    [France]="fr|811|Paris|45.152.181.7|France"
    [Germany]="de|1052|Frankfurt|217.138.216.124|Germany"
    [India]="in|133|Mumbai|103.211.22.9|India"
    [Ireland]="ie|108|Dublin|77.81.139.21|Ireland"
    [Italy]="it|201|Milan|217.138.197.84|Italy"
    [Japan]="jp|612|Tokyo|156.146.35.90|Japan"
    [Mexico]="mx|80|Mexico City|149.102.239.18|Mexico"
    [Netherlands]="nl|925|Amsterdam|213.232.87.12|Netherlands"
    [Norway]="no|187|Oslo|185.206.225.30|Norway"
    [Poland]="pl|128|Warsaw|37.120.211.59|Poland"
    [Portugal]="pt|79|Lisbon|195.158.248.20|Portugal"
    [Singapore]="sg|524|Singapore|185.205.12.70|Singapore"
    [Spain]="es|143|Madrid|37.120.199.11|Spain"
    [Sweden]="se|508|Stockholm|195.47.238.73|Sweden"
    [Switzerland]="ch|318|Zurich|185.230.125.34|Switzerland"
    [United_Kingdom]="uk|2160|London|185.169.255.9|United Kingdom"
    [United_States]="us|9418|New York|185.244.215.36|United States"
)

# Field N (1 to 5) of a country's entry.
field() {
    local -a f
    IFS='|' read -r -a f <<<"${servers[$1]}"
    printf '%s' "${f[$2 - 1]}"
}

# The id matching a country argument, without case ("united states" too).
match() {
    local want id
    want="${1// /_}"
    for id in "${!servers[@]}"; do
        [[ "${id,,}" == "${want,,}" ]] && { printf '%s' "$id"; return; }
    done
    return 1
}
