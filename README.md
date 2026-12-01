# Għadni Ħajja

## About the performance

*Għadni Ħajja* (I Am Still Alive) is a VR choreographic experiment produced by the Performing Heritage working group of [IMPULSE](https://euimpulse.eu/).

This 15-minute virtual reality (VR) and mixed reality (MR) experience explores the creative possibilities of digitised heritage assets for storytelling and performance.

As a research experiment, the work does not aim to present a finalised performance outcome. Instead, it invites audiences into an immersive and engaging performance experience that explores new relationships between dance, heritage and digital technology.

The performance can be configured to run simultaneously for multiple participants over a wireless local area network (WLAN), or as a standalone experience in solo mode.

## About this repository

This repository contains the Godot project associated with the performance, including its virtual environments, 3D models, audio, video, scenes and interaction scripts.

## Technical overview

- **Godot Engine:** `v4.5.1.stable.official [f62fdbde1]`
- Virtual reality (VR) and mixed reality (MR)
- OpenXR and hand tracking
- Audio and visual media
- Networked multiplayer over WLAN and solo mode

## Getting started

1. Clone this repository using GitHub Desktop or Git.
2. Ensure Git LFS is installed and that large media assets have been retrieved.
3. Open Godot Engine 4.5.1 Stable and import the `project.godot` file.
4. Configure compatible XR hardware and the network settings as required by your setup. For multiplayer, connect participating devices to the same local network and configure the host IP address. For solo mode, use the appropriate project settings.
5. Run the project using the Godot editor or configure an appropriate export for your device.

## Repository structure

| Path | Description |
| --- | --- |
| `addons/` | Project extensions and plugins |
| `assets/` | Audio, video, models, materials and other resources |
| `scenes/` | Godot scenes |
| `scripts/` | Project scripts |
| `android/` | Android export configuration and build template |
| `project.godot` | Main Godot project configuration |

## Credits

| Role | Name |
| --- | --- |
| Executive Director | ADNAN HADŽI |
| Artistic Direction & Choreography | PAULA GUZZANTI |
| Sound Artist & Researcher | LUKA PRINČIČ |
| 3D Modelling & Animation | LYNN ZAMMIT RUSSELL |
| Animation & Game Development | ELENA SAID |
| Music Composer | VERONIQUE VELLA |
| Singer | RACHEL FABRI |
| Singer | SEAN BORG |
| Dancer | SARAH SAMMUT |

## Additional attribution

| Asset | Creator | Source | Licence |
| --- | --- | --- | --- |
| Tower Crane | Chamod1999 | Sketchfab | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| Temple Spirit Dress | Elvaerwyn | MakeHuman Community | CC BY |
| Temple Spirit Hair | punkduck | MakeHuman Community | CC BY |

Assets modified and animated for this production.

## Special thanks

- Heritage Malta
- Magna Żmien

## Health and safety notice

This is an experimental immersive experience involving VR/MR technology. Participation is voluntary. Virtual reality may cause motion sickness, dizziness, nausea, disorientation, eye strain or loss of balance. Some users may be sensitive to flashing lights or visual effects.

- Read and follow the safety instructions provided by your XR hardware manufacturer, including age restrictions and relevant health warnings.
- Ensure that the physical play area is clear of obstacles, cables and other hazards. Maintain a safe distance from other participants, particularly during shared experiences.
- Do not use the experience in an unsafe environment. Supervision or assistance is recommended where appropriate.
- Stop immediately if you experience discomfort, dizziness, nausea, visual disturbances or loss of balance. Seek medical advice if symptoms persist or if you have concerns about whether VR is suitable for you.
- Take breaks as needed and do not resume until you feel well and fully oriented.

## Disclaimer and limitation of liability

This project is provided for artistic and research purposes on an **as-is** and **as-available** basis, without warranties of any kind, express or implied, to the extent permitted by applicable law. It is an experimental work and may contain errors, technical limitations or unexpected behaviour.

Users and operators are responsible for assessing the suitability of the experience, configuring their equipment correctly, providing an appropriate physical environment and following relevant safety guidance. Use of the software and participation in the experience are at the user's own risk, subject to applicable law.

To the maximum extent permitted by applicable law, the creators, developers, contributors and participating organisations disclaim liability for injury, loss, damage, equipment failure or other harm arising from the use of, inability to use, or participation in the experience, including modified versions and third-party deployments.

Nothing in this notice excludes or limits liability where such exclusion or limitation is prohibited by applicable law, or restricts any non-waivable statutory rights.

## Media, intellectual property and permissions

The project contains performance-related audiovisual material, digitised heritage assets and third-party resources. Public access to this repository does not by itself grant permission to reuse or redistribute its artistic content or software. Third-party assets remain subject to their respective licences, and nothing in this README restricts permissions expressly granted under those licences.

Refer to the applicable licences and rights-holder permissions before reusing, modifying, redistributing or publicly presenting the material. Preserve all required attributions when reusing third-party assets.
