# The boar

He is glad about a break when it is done. A hundred small stories of two to four seconds, and larger ones for medals. The best thing a break brought decides which one
(`ios/Core/Sources/Mascot/Casting.swift`), in this order:

| when | story | what happens |
| --- | --- | --- |
| a new medal for reps | `rock` | runs into a rock, and it stands. He steps back, scrapes the ground, and runs again in his own fire: it breaks, and the medal was inside. See [below](#a-new-medal) |
| a new medal for height | `peak` | runs up a mountain, through the clouds, and leaps to the top. A spark of his mane lights a large fire there, the medal flies out of it, and far mountains answer with fires of their own. See [below](#a-new-medal) |
| a new medal for the weight of all push-ups | `car`, `elephant`, `longneck`, `whale` | looks up, and there it falls: a car, an elephant, a dinosaur or a whale, on his back. Flat, half way up, down again; then his mane blazes, he presses it up and throws it, and the medal flies out. It turns over itself, lands beside him and is glad with him. See [below](#a-new-medal) |
| a new medal for distance | `road` | races along a road at night, faster than his own fire, and brakes with all four hooves in front of a golden stone. The fire comes after him, runs under him into the stone, and the medal flies out. See [below](#a-new-medal) |
| a new medal for a quick start | `thunder` | clouds, and lightning strikes him. It does not hurt: he crackles, is off faster than his own shadow, and draws a bolt into the sky himself. It strikes the ground and the medal flies out. His shadow comes running after him, out of breath. See [below](#a-new-medal) |
| the rarest medal, "overcoming" | `globe` | the Earth comes down on his back. Seven push-ups, one for each day, each quicker than the one before; the Earth turns faster, and a star lights up with each. Then he throws it up, the sun rises behind it, and the medal comes out of the light. The Earth lands beside him, as large as a ball. See [below](#a-new-medal) |
| a new medal for a week, four weeks or a month | `town` | on a roof over a town that sleeps. He stamps, and windows light up; once more, and with all four hooves: rockets go up from the roofs, and the medal comes out of the largest one. See [below](#a-new-medal) |
| any other new medal | `meteor` | falls from the sky with fire behind him; the medal flies out of the hole, and his mane blows like a cape. See [below](#a-new-medal) |
| nothing but a record, best day or week | `record` | the old records hang over him like the bar of a high jump, one above the other: he flies up through all of them, and the medal comes out of the golden one. He falls back, over himself and on his feet. See [below](#a-new-medal) |
| nothing but back after a pause | `rekindle` | the flame is small; a deep breath, a shake, and it is up again. No reproach |
| the tenth bolt made a freeze | `snow` | a snowflake sits down on his nose, he sneezes snow |
| 5, 10, 20, 30, 50, 75, 100 days, then every 50, and 365 | `rocket` | shakes, roars, off the screen and down again |
| every break of the day done or passed | `perfect` | a lap with a burning trail, a somersault, sparks |
| the day begins to count | `bolt` | snaps up a falling bolt, carries it proudly, throws it into his mane |
| a set on top of the schedule, not a walk | `lift` | a kettlebell falls down, he lifts it, trembling |
| anything else | one of the others | never the same again before all that fit were seen, see below |
| the very first screen | `dash` | he runs in and skids. Nothing is done yet: he only says hello |
| the setup, before the phone asks for the calendar | `meeting` | he runs in, sits down in front of a calendar and waits: the busy hour melts away, a tick, and up he is. Where he lands the calendar hops, too |
| Today, nothing left to do: day off, time off, all done | `sleep` | asleep on the card, a bubble at his nose |
| the widgets on the Home Screen | sixteen pictures | see [below](#in-the-widgets) |
| Today, a freeze was used | `thaw` | bursts out of a block of ice and shakes himself |

- The result and the button are there at once. Nobody waits or taps for him.
- He is never sad, angry or disappointed, and never appears because somebody did not move. No notification comes from him.
- Never on the alarm, or after a break that was passed. During a set only [to help](#when-a-set-gets-hard). One boar on a screen. In the widgets he is gone while a break rings.
- With streaks hidden: no `snow`, `rocket` and `bolt`, and `rekindle` only with its medal. His mane is higher with each day in a row, by a third at most.
- With Reduce Motion he stands still. VoiceOver reads the title, not him.
- Settings, "Show the boar", brings a plain check back.

## A new medal

It is rare, so it is loud: night, a blow, light, the medal of metal over him, a fanfare, and at the end he oinks. `ios/App/Design/MedalScene.swift`.

- It happens on the page with the result, which has its button all the time. No page of its own, no tap more, and it ends by itself after less than five seconds, those for height, distance and weight after a little more.
- After a meeting pass a medal stands in the panel, without a scene and without a sound.
- Of several medals one is large (`Award.largest`), the others stand below it. The large one decides which scene it is.
- One clock for the boar, the medal, both sounds and the knock in the hand. It starts when the medal is ready to be drawn.
- The sound keeps to silent mode and lets other music play on. "Sounds with medals and in a set" in Settings switches it off. The phone still vibrates.
- With the boar hidden the medal comes alone. With Reduce Motion everything is there at once, with the fanfare only.
- He wears no cape and no mask. His mane does it.

## When a set gets hard

The last push-ups are the ones that count, and the ones people give up. Then he comes, stands on the lower edge of the picture and does them along: as low as
the person is, at every moment, eyes shut when it is hard. `Support.swift` draws him, `Effort.swift` in `Core` decides.

- Hard means: the way up takes one and a half times as long as in the first three push-ups of the same set, or the next one comes after a rest twice as
  long, and a little more in both cases. Everybody is compared with themselves, nobody with a norm.
- Only near the end, with the last third to do: from two push-ups left to five. Once in a break, not at every rep.
- He never comes because somebody stops. The way up has to be under way, or the next push-up begun. After eight seconds without one he goes.
- He counts nothing. The counter, the figure, the time and the way out stay as they are, and stay free.
- The app says "Almost there", not he. He oinks when he comes and once with each push-up after that, by the rules for the sounds of a medal.
- With the last push-up the set is over at once, as always.
- Text at the largest sizes needs the room: the words come alone. With Reduce Motion he stands still.
- How hard it was is not kept. Once there is a medal for it, "pushed through", with its day and nothing else. For "overcoming" two things of each set are kept for eight days, how long it took and whether it was hard, only with 20 push-ups every 20 minutes, and not after the medal. In a debug build the seconds of each push-up are in the log of the app, to find the right numbers.

## In the widgets

Whole pictures, painted by a program on the Mac: `tools/widget-art/draw.sh` writes them to `ios/AlarmUI/Art.xcassets`, `draw.sh sheet <folder>` shows all of
them on one page. Each comes square and wide; the large widget goes on below the wide one in a colour of its own. `GlanceArt.swift` chooses:

| when | picture |
| --- | --- |
| waiting, 5 to 11 | `peek`, `sail`, `meadow` in turn, another one with every break and every day |
| waiting, 11 to 17 | `surf`, `pushup`, `meadow`, `dive`, `lift`, `sail`, `sled` |
| waiting, 17 to 21 | `swing`, `camp` |
| waiting, at night | `moon`, `camp` |
| 5 minutes before a break | `ready`: only his eyes over the edge |
| it rings | `ring`: a clock, and nobody else |
| the day counts and is over | `party` |
| the day is over | `sleep` |
| a meeting, a day off, time off | `beach` |
| he is hidden, or there is nothing to wait for | the empty `peek`, `sail`, `swing` or `moon` |

No words and no digits in them, no clothes on him, and a dark sky at the top left for the white text. On a tinted or clear Home Screen the system greys them.

## After an ordinary break

What goes with the exercise, or with any of them. Of those one that was never seen, or else the one seen longest ago; the table `stories` in the
database keeps that. So there are 51 to go round with squats, 48 with push-ups, 66 with both in one break, 57 with a walk, and 90 when they take turns.

### Squats: down and up, jumps, balance

| story | what happens |
| --- | --- |
| `squat` | Two squats and a leap. |
| `upright` | On two legs, as people do it. |
| `log` | With a log on his back. |
| `planes` | One for each paper plane. Down! |
| `pump` | They fill a balloon. One too many. |
| `header` | A ball comes down on his head: once, twice, higher, and there it stays. |
| `trampoline` | Down on a trampoline, up, over, and up out of the picture. |
| `circus` | As in the circus: in on a ball that is larger than he is brave. |
| `rope` | With a rope: four times, and the last ones quicker. |
| `puddle` | The larger the puddle, the better. |
| `seesaw` | A board over a stone, him on one end. Something heavy falls on the other. |
| `mushroom` | That one is soft. Once more. |
| `frog` | First the frog over him, then he over the frog. |
| `pogo` | Hop, hop, hop. |
| `unicycle` | One wheel, four hooves. |
| `surf` | The wave is right behind him. That is where it belongs. |
| `dance` | He hears music. |
| `cannon` | Out of a cannon, over himself, and on his feet. |

### Push-ups: strength, front hooves, close to the ground

| story | what happens |
| --- | --- |
| `pushup` | Two push-ups and a hard third. |
| `clap` | And off the ground with all four. |
| `onefoot` | With one hoof, because he can. Then the other. |
| `stack` | A stone more each time. Then all of them off. |
| `quake` | It is not him going up, it is the ground going down. |
| `drums` | Two drums, and he knows only one piece. |
| `juggle` | Three embers of his own, kept in the air with the front hooves. |
| `dig` | Where is he? Under there. The hill comes nearer. |
| `turnip` | It does not want to come out. It comes out. |
| `nut` | Once. Twice. Then with a run-up. |
| `tower` | A tower. He puts the last one on top, very, very carefully. |
| `headspin` | On his head, and faster than anybody can look. |
| `cartwheel` | Two wheels across the grass. |
| `bowling` | He is the ball. All ten? All of them. |
| `roll` | He comes in as a ball, and then the world goes on turning. |

### A walk: on his way somewhere

| story | what happens |
| --- | --- |
| `trot` | Over a meadow, and a leap over a stone. |
| `leaves` | Straight through the leaves. |
| `stones` | Over the water, from stone to stone. |
| `hurdles` | And three hurdles on the way. |
| `tightrope` | High up on a rope, and do not look down. |
| `hopscotch` | One, two, one, two. Every child knows how. |
| `stairs` | He takes the stairs. Of course he does. |
| `dash` | He runs in and skids. |
| `chase` | He hunts an ember of his own mane. |
| `skate` | In on a board, a jump with it, and off. The board goes on alone. |
| `kite` | The wind has his kite, and the kite has him. |
| `snowball` | The ball of snow grows on the way, and will not wait for him. |
| `sled` | Sitting on a sled, in a cloud of snow. |
| `snail` | Somebody has the right of way. |
| `moonwalk` | He walks forward and goes backward. How does he do it? |
| `tiptoe` | On tiptoe. Did somebody hear that? No. Good. |
| `banana` | Of all places, there. |
| `windy` | Against the wind. And then it stops. |
| `tailchase` | What is that behind him? After it, round and round. |
| `wheel` | In a wheel, faster and faster. And then it does not stop when he does. |
| `ring` | Through a ring of fire. For a fire boar that is not much. |
| `hotair` | Hot air goes up, and he has plenty. |
| `rainbow` | Where he runs, a rainbow stays. |
| `finish` | The finish, and nobody was faster. |

### Any exercise

| story | what happens |
| --- | --- |
| `balloon` | A balloon takes him along. It bursts, and that was fun. |
| `butterfly` | A butterfly takes a rest on his nose. He does not breathe. |
| `apple` | An apple on the head. Well then: lunch. |
| `bush` | Two ears in a bush. Left, right, nobody there: out! |
| `glass` | Up to the glass he comes: is somebody there? |
| `afar` | From far, far away. |
| `backrub` | On his back, all four in the air: that is the best place to scratch. |
| `wake` | Asleep. A yawn, a stretch at both ends, and the fire is up as well. |
| `papers` | Under all that paper somebody is still alive. |
| `star` | A star falls. He shuts his eyes and wishes. |
| `bubbles` | Soap bubbles. He gets them all, and the last one gets him. |
| `gift` | A present, and what is in it moves. |
| `popcorn` | Corn falls into the fire on his head. What happens then is known. |
| `toast` | A marshmallow over his own fire. Golden, please. |
| `candles` | Three candles. He only has to walk past. |
| `fireworks` | He lights the fuse, ducks, and looks up. |
| `clock` | The alarm rings. He knows what to do with it. |
| `rain` | Rain, but he has a leaf. A large one. |
| `cloud` | A cloud brings him. When it has rained itself out, he is there. |
| `dandelion` | A deep breath, and off they fly. |
| `flower` | Something is growing there. He helps with a little warmth. |
| `bee` | A bee is interested in him. Not for long, he hopes. |
| `bird` | A bird sings on his head, so he keeps time. |
| `pinwheel` | He blows, it turns. He blows harder. |
| `laptop` | Enough of that. |
| `podium` | Up on the first place. He looks around: who else? |
| `curtain` | The curtain opens. A bow, and thank you. |
| `hiccup` | Hiccups, each larger than the one before. He holds his breath. |
| `poof` | Here! No, there! Behind you! |
| `peek` | Round the corner of the picture. And round the other one. And from above? |
| `tiny` | So small? He breathes in, three times. |
| `feather` | The feather must not touch the ground. |
| `chair` | A chair that turns, and nobody is looking. |

### A new one

- An idea of its own. The same movement with another thing in his mouth is not a new story.
- Four seconds at most, and at the end he stands where he always stands. `StoryTests` finds a jerk, a hoof in the ground and a wrong end.
- No clothes, no words, no second boar, no fire from his nose.
- One moment of it must work as a still picture, for Reduce Motion.

`-catalog 11` shows all of them in a debug build. The drawing itself is not under the GPL, see [ARTWORK.md](../ARTWORK.md).
