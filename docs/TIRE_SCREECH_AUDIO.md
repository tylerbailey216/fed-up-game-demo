# Supplied tire screech - December 10, 2026

The user requested replacement of the procedural tire-squeal sound with
`D:/FedUp Driver/Vehicle Tires Screeching, 5-7 Seconds.mp3`.

The unchanged original is archived at `assets/audio/sources/tire_screech.mp3`.
Its embedded metadata identifies Suno creation, artist `gbailey216`, and source ID
`24e7e166-d7d1-4b9e-9d63-a131d8c9b3da`. This is user-supplied AI-assisted audio;
the integration script does not generate audio. The filename describes 5-7
seconds, but the actual supplied file is approximately 2.814 seconds.

`python tools/import_tire_screech.py` deterministically decodes the audio stream
to stereo 48 kHz, 16-bit PCM at `assets/audio/tire_squeal.wav`, without resampling,
normalization, trimming, or added effects. The embedded cover image is excluded.
Pass a source path as its optional argument to replace the archived original.

The existing shared game-audio player retains its looping, speed-sensitive pitch,
master-volume control, and braking/cornering activation. PC, phone, tablet,
Mayhem and Zen use the same runtime asset. `tools/build_audio.py` no longer
overwrites the supplied tire recording.
