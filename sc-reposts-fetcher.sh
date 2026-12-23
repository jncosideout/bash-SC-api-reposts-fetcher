#!/usr/bin/env bash

if [ -s "error.txt" ]; then
    read -n 1 -p "error.txt exists. Remove? y/n" choice
    echo ""
    if [ $choice = "y" ]; then
        rm error.txt
    fi
fi
if [ -s "newSongList.txt" ]; then
    read -n 1 -p "newSongList.txt exists. Remove? y/n" choice
    echo ""
    if [ $choice = "y" ]; then
        rm newSongList.txt
    fi
fi

source .env
SOURCED_ENV=1
source sc-get-api-token.sh
source sc-refresh-token.sh
resetApiToken() {
    BEARER_TOKEN=$(jq -r '.access_token' <<< "$authResponseJson")
    REFRESH_TOKEN=$(jq -r '.refresh_token' <<< "$authResponseJson")
    local expires_in=$(jq -r '.expires_in' <<< "$authResponseJson")
    local fetch_time=$(jq -r '.fetch_time' <<< "$authResponseJson")
    TOKEN_EXPIRATION=$((${fetch_time:-$(date +%s)} + ${expires_in:-0}))
}
resetApiToken
SONG_LIMIT=200
PAUSE=$(( 1 + SONG_LIMIT / 50 ))
REPOSTS_ENDPOINT="https://api.soundcloud.com/users/soundcloud%3Ausers%3A${USER_ID}/reposts/tracks?access=playable,preview,blocked&limit=${SONG_LIMIT}&linked_partitioning=true"

tokenHasExpired() { [ $(date +%s) -ge ${TOKEN_EXPIRATION:-0} ]; }

dumpJsonErrors() {
    local errorMessage="~~~ $1 ~~~ $(date +%s)"
    echo "=============================" | tee -a error.txt
    echo "Last http response code=$HTTP_RESP_CODE" | tee -a error.txt
    echo "$errorMessage" | tee -a error.txt
    echo "~~~~~~~~~ JSON DUMP ~~~~~~~~~" | tee -a error.txt
    jq . <<< "$RESPONSE_JSON" | tee -a error.txt
}

requestSongs() {
    local songCollection
    while
        if tokenHasExpired; then break; fi
        echo "requesting songs $(date +%s)" | tee -a error.txt
        RESPONSE_JSON="$( curl -sS -X 'GET' \
                        "$REPOSTS_ENDPOINT" \
                        -H 'accept: application/json; charset=utf-8' \
                        -H "Authorization: Bearer $BEARER_TOKEN" \
                        2>> error.txt
                    )" || {
                        echo "~~~~~~~~~~ curl error getting songs ~~~~~~~~~~" | tee -a error.txt
                        echo "~~~~~~~~~~ URL ~~~~~~~~~~" | tee -a error.txt
                        echo "$REPOSTS_ENDPOINT" | tee -a error.txt
                        echo "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~" | tee -a error.txt
                    }
        # RESPONSE_JSON=$(< sample-reposts-resp.json) # uncomment for testing
        sleep $PAUSE
        
        # Only error responses have the http 'code' field
        HTTP_RESP_CODE=$(jq -er '.code' <<< "$RESPONSE_JSON")
        
        songCollection=$(jq -er '.collection' <<< "$RESPONSE_JSON" 2>> error.txt) || dumpJsonErrors "jq failed to parse song .collection"

        # check while-loop condition
        [ "$HTTP_RESP_CODE" = 'null' ]
    do
        if [ "$songCollection" != 'null' ] && \
            echo "$songCollection" | jq --exit-status 'isempty(.[]) | not' >/dev/null;
        then
            echo "got songs $(date +%s)" | tee -a error.txt
            jq -r '.[].permalink_url' <<< "$songCollection" | cut -d '?' -f 1 >> newSongList.txt
        else
            echo "==============================" | tee -a error.txt
            echo "No songs collected" | tee -a error.txt
            dumpJsonErrors "=======writing last response========"
        fi

        REPOSTS_ENDPOINT=$(jq -r '.next_href' <<< "$RESPONSE_JSON")
        
        if [ "$REPOSTS_ENDPOINT" = 'null' ] || \
            echo "$RESPONSE_JSON" | jq --exit-status '.next_href == ""' >/dev/null;
        then
            echo "==============================" | tee -a error.txt
            echo "No more songs to collect" | tee -a error.txt
            dumpJsonErrors "=======writing last response========"
            exit
        fi
    done
}

echo "Starting fetch" | tee -a error.txt
startTime="$(date +%s)"
while
    requestSongs
    # check while-loop condition
    [ "$HTTP_RESP_CODE" != 'null' ] || tokenHasExpired
do
    echo "===============" | tee -a error.txt
    echo "Refreshing api token $(date +%s)" | tee -a error.txt
    refreshApiToken "$REFRESH_TOKEN"
    resetApiToken
done
endTime="$(date +%s)"
totalTime=((endTime - startTime))
echo "Finished $endTime. Total time= $totalTime" | tee -a error.txt
