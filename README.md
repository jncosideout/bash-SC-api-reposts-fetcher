# SoundCloud api reposts fetcher bash script
Get all the urls of the songs reposted by a SoundCloud user
## About
I run [a bot on the Fediverse that reposts all the songs I repost on SoundCloud.](https://github.com/jncosideout/SoundCloud-Mastodon-repost-bot)
It reads the song urls from a text file.
Previously I had to [scrape my songs from my public reposts page](https://github.com/jncosideout/SC-reposts-webscraper) because SoundCloud made access to their api onerous.

But over the years, I reposted so many thousands of songs that my webscraper couldn't handle the memory load. And battling SoundCloud's anti-scraping measures has been an uphill battle. So I relented and paid for an account just to get api keys.

Now I use the api directly with these bash scripts. It is much faster too (minutes vs hours spent by the webscraper). At the moment of creating this README, I have over 13,000 songs, and that's not counting songs I have reposted that artists have taken down. Another reason why maintaining my reposts list is more important than just adding the new songs: artists are fickle and take down their songs from SC. That makes the urls unusable, but SoundCloud leaves them up without returning a 404. So my bot can't tell if a song was taken down, and I just have to rescrape, or now, refetch them all.
## How to use these scripts
1. [Register an app with SoundCloud.com](https://soundcloud.com/you/apps/new) to get api keys
2. Add your CLIENT_SECRET and CLIENT_ID to .env
3. Get the "user_urn" of the SC profile you want to target by running `sc-user-query.sh <your_SC_profile_handle>` then add it to the USER_ID field of the .env file
4. Run sc-reposts-fetcher.sh
## Resources
- https://developers.soundcloud.com/docs/api/guide
- https://developers.soundcloud.com/docs/api/rate-limits
- https://developers.soundcloud.com/docs/api/explorer/open-api