## ADDED Requirements

### Requirement: Streamed video is capped at 1080p when a 1080p-or-lower stream exists
The installed `mpv.conf` SHALL set `ytdl-format` so that yt-dlp picks a stream at
or under 1080p (or of unknown height) whenever the site offers one, whether the
site serves split video and audio streams or only combined streams. Only when no
such stream exists SHALL it fall back to the best combined stream at any height.

#### Scenario: Split streams available
- **WHEN** mpv plays a URL whose site offers separate video and audio streams, including some at or under 1080p
- **THEN** yt-dlp selects the best video stream at or under 1080p merged with the best audio stream

#### Scenario: Only combined streams available
- **WHEN** mpv plays a URL whose site offers only combined streams, some above 1080p and some at or under 1080p
- **THEN** yt-dlp selects the best combined stream at or under 1080p, not a higher-resolution one

#### Scenario: Nothing at or under 1080p
- **WHEN** the site offers only combined streams, all above 1080p
- **THEN** yt-dlp falls back to the best combined stream and playback still starts
