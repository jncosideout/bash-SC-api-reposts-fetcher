#!/usr/bin/env bash

source .env
SOURCED_ENV=1
source sc-get-api-token.sh
source sc-refresh-token.sh
resetApiToken() {
    BEARER_TOKEN=$(jq -r '.access_token' <<< "$authResponseJson")
    REFRESH_TOKEN=$(jq -r '.refresh_token' <<< "$authResponseJson")
    TOKEN_EXPIRATION=$(jq -r '.expires_in' <<< "$authResponseJson")
    TOKEN_EXPIRATION=$(($(date +%s) + ${TOKEN_EXPIRATION:-0}))
}
resetApiToken
SONG_LIMIT=200
PAUSE=$(( 1 + SONG_LIMIT / 50 ))
REPOSTS_ENDPOINT="https://api.soundcloud.com/users/soundcloud%3Ausers%3A${USER_ID}/reposts/tracks?access=playable,preview,blocked&limit=${SONG_LIMIT}&linked_partitioning=true"

tokenHasExpired() { [ $(date +%s) -ge ${TOKEN_EXPIRATION:-0} ]; }

dumpJsonErrors() {
    local errorMessage="~~~ $1 ~~~"
    echo "=============================" >> error.txt
    echo "$errorMessage" >> error.txt
    echo "~~~~~~~~~ JSON DUMP ~~~~~~~~~" >> error.txt
    jq . <<< "$RESPONSE_JSON" >> error.txt
}

requestSongs() {
    local songCollection
    while
        if tokenHasExpired; then break; fi
        echo "requesting songs"
        RESPONSE_JSON="$( curl -sS -X 'GET' \
                        "$REPOSTS_ENDPOINT" \
                        -H 'accept: application/json; charset=utf-8' \
                        -H "Authorization: Bearer $BEARER_TOKEN" \
                        2>> error.txt
                    )" || echo "~~~~~~~~~~ curl error getting songs ~~~~~~~~~~" >> error.txt \
                       && echo "~~~~~~~~~~ TOKEN ~~~~~~~~~~ \n $BEARER_TOKEN" >> error.txt
        # RESPONSE_JSON=$(< sample-reposts-resp.json) # uncomment for testing
        sleep $PAUSE
        songCollection=$(jq -er '.collection' <<< "$RESPONSE_JSON" 2>> error.txt) || dumpJsonErrors "jq failed to parse song .collection"
        
        # Only error responses have the http 'code' field
        HTTP_RESP_CODE=$(jq -er '.code' <<< "$RESPONSE_JSON") || dumpJsonErrors "jq failed to parse HTTP .code"
        # check while-loop condition
        [ "$HTTP_RESP_CODE" = 'null' ]
    do
        if [ "$songCollection" != 'null' ] && \
            echo "$songCollection" | jq --exit-status 'isempty(.[]) | not' >/dev/null 2>> error.txt;
        then
            echo "got songs"
            jq -r '.[].permalink_url' <<< "$songCollection" | cut -d '?' -f 1 >> newSongList.txt
            REPOSTS_ENDPOINT=$(jq -r '.next_href' <<< "$RESPONSE_JSON")
        else
            echo "No songs collected"
            echo "=======writing last-response.json========"
            jq . <<< "$RESPONSE_JSON" > last-response.json
            exit
        fi
        if [ "$REPOSTS_ENDPOINT" = 'null' ] || \
            echo "$RESPONSE_JSON" | jq --exit-status '.next_href == ""' >/dev/null 2>> error.txt;
        then
            echo "No more songs to collect"
            echo "=======writing last-response.json========"
            jq . <<< "$RESPONSE_JSON" > last-response.json
            exit
        fi
    done
}

while
    requestSongs
    # check while-loop condition
    [ "$HTTP_RESP_CODE" != 'null' ] || tokenHasExpired
do
    dumpJsonErrors "Dump json and HTTP code before refreshApiToken. HTTP=$HTTP_RESP_CODE"
    echo "Refreshing api token"
    refreshApiToken "$REFRESH_TOKEN"
    resetApiToken
done
echo "Finished"
