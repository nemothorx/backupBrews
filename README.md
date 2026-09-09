# backupBrews

Linux scripts for backing up brews created on https://homebrewery.naturalcrit.com


# getBrew.sh

A new implementation of the backupBrews concept, with differing flexibility

## getBrew -isms
- handle alternate homebrewery URLs (ie, localhost install)
- detects git repo and uses filename without version/date in it
- obtains markdown from /download/, does not require cleaning up
- obtains additional metadata from /share/


# backupBrews.sh

Script written by u/Thurse and found from the homebrewery FAQ:
- https://www.reddit.com/r/homebrewery/wiki/faq/#wiki_backing_up_brews_with_linux

This repo includes the backupbrews revision history:

* Version 0.2.6 from the same URL as 0.2.5, late Apr 2024. 
  - Change based on comments here: https://www.reddit.com/r/homebrewery/comments/11m931r/comment/jmg8ho8/

* Version 0.2.5 obtained from original pastebin, late May 2023
  - https://pastebin.com/hkx0NXid


# brewmap2urls.sh

Convert my local "publications_map.csv" file (editURL,shareID,name) into two full URLs


## backupbrew -isms
- save to an arbitrary location
- sanity check brew exists before attempting to obtain
- retrieve multiple brews from a single commandline
- alter output verbosity
- alter date format for saved filenames
- obtains markdown from /source/ URL, then cleans it up


