# getBrew.sh

A new implementation of the backupBrews concept, with differing flexibility

## backupbrew -isms
- save to an arbitrary location
- sanity check brew exists before attempting to obtain
- can retrieve multiple from a single commandline
- alter output verbosity
- alter date format in output filenames
- obtains markdown from /source/ URL, then cleans it up

## getBrew -isms
- handle alternate homebrewery URLs (ie, localhost install)
- save to names suitable for git (ie, no date or version number in filename)
- output suitable for inclusion in a git log
- obtains markdown from /download/, does not require cleaning up
- obtains additional metadata from /share/


# backupBrews.sh

For backing up brews created on https://homebrewery.naturalcrit.com

Script written by u/Thurse and found from the homebrewery FAQ:
- https://www.reddit.com/r/homebrewery/wiki/faq/#wiki_backing_up_brews_with_linux

This repo created by Nemo in May 2025 (after much procrastination)

## Version log
* Version 0.2.6 from the same URL as 0.2.5, late Apr 2024. 
  - Change based on comments here: https://www.reddit.com/r/homebrewery/comments/11m931r/comment/jmg8ho8/

* Version 0.2.5 obtained from original pastebin, late May 2023
  - https://pastebin.com/hkx0NXid

