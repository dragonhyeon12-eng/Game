class_name Words
extends RefCounted
## Every word in the game, in both languages.

const T := {
	# the start
	"start": ["Get on", "타기"], "resume": ["Keep riding", "계속 타기"], "again": ["Start over", "처음부터"], "again_sure": ["Tap again to start over", "한 번 더 누르면 처음부터"],
	"sub": ["a quiet ride, before DREAM PROTOCOL", "드림 프로토콜 이전의, 조용한 이야기"],
	"tip_touch": ["Left thumb to walk, right thumb to look. There's nothing to win and nothing to run from.", "왼손으로 걷고, 오른손으로 둘러보세요. 이길 것도, 도망칠 것도 없습니다."],
	"tip_keys": ["W A S D to walk, mouse to look, E to do things. There's nothing to win and nothing to run from.", "WASD로 걷고, 마우스로 둘러보고, E로 행동합니다. 이길 것도, 도망칠 것도 없습니다."],
	"menu": ["Menu", "메뉴"], "back": ["Go back to the dream", "꿈으로 돌아가기"], "sound": ["Sound", "소리"], "look": ["Look speed", "시점 속도"], "fisheye": ["Fisheye", "어안 렌즈"], "hiss": ["Static", "화면 노이즈"], "picture": ["Picture: ", "화질: "], "q_auto": ["AUTO", "자동"], "q0": ["LOW", "낮음"], "q1": ["MEDIUM", "보통"], "q2": ["HIGH", "높음"], "q3": ["ULTRA", "최고"],
	"language": ["한국어로", "In English"],
	"to_train": ["Back to the train", "열차로 돌아가기"], "to_title": ["Back to the start", "처음 화면으로"],
	# things to do
	"sit": ["Sit down", "앉기"], "sit_here": ["Sit in the grass", "풀밭에 앉기"], "stand": ["Get up", "일어나기"], "off": ["Get off at: ", "내리기: "], "choose": ["Choose a stop", "내릴 곳 고르기"],
	"door": ["Go through", "들어가기"], "door_train": ["Back to the train", "열차로 돌아가기"], "in": ["breathe in", "들이쉬고"], "out": ["breathe out", "내쉬고"],
	"kite": ["Pick up the kite", "연 줍기"], "tie": ["Tie the kite to the post", "연을 기둥에 묶기"], "whistle": ["Whistle", "휘파람 불기"], "crawl": ["Into the drain", "배수관 안으로"],
	"boat": ["Take a paper boat", "종이배 집기"], "float": ["Set it on the water", "물에 띄우기"], "tea": ["Pour the tea", "차 따르기"], "lie": ["Close your eyes", "눈 감기"],
	# the stops
	"train": ["THE 0:37", "0:37 열차"], "hill": ["The House on the Hill", "언덕 위의 집"], "verge": ["The Wires", "전깃줄"], "pool": ["The Long Pool", "긴 수영장"],
	"terrace": ["The Terrace", "테라스"], "cloud": ["The Room above the Clouds", "구름 위의 방"],
	"next": ["Next stop", "다음 정차역"],
	# thoughts
	"train_0": ["I know this train. It comes when I've been asleep for a while.", "아는 열차다. 잠든 지 한참 되면 온다."],
	"train_1": ["Nobody ever checks for a ticket.", "아무도 표를 검사하지 않는다."],
	"train_2": ["There were fewer flowers yesterday.", "어제는 꽃이 더 적었는데."],
	"train_3": ["They're the ones from outside. They followed me in.", "밖에 있던 꽃들이다. 나를 따라 들어왔다."],
	"train_4": ["I should tell somebody about this place. I never remember to.", "누군가에게 이곳 얘기를 해야 하는데, 늘 잊어버린다."],
	"train_5": ["Somewhere past the last stop, a clock says 0:37. It always says that.", "마지막 정차역 너머 어딘가의 시계는 0:37이다. 언제나 그렇다."],
	"hill_0": ["Somebody lives up there. I think it's me, later on.", "저 위에 누가 산다. 아마 나중의 나일 것이다."],
	"hill_1": ["It pulls, a little. Like it wants to show me something.", "연이 살짝 당긴다. 뭔가 보여 주고 싶은 것처럼."],
	"hill_2": ["From up here you can't see any roads at all.", "여기서는 길이 하나도 보이지 않는다."],
	"hill_3": ["The kite can keep watch now.", "이제 연이 대신 지켜볼 것이다."],
	"hill_sit": ["The grass is warm. It must have been sunny here all day.", "풀이 따뜻하다. 여긴 하루 종일 맑았나 보다."],
	"verge_0": ["I used to walk home along a road like this.", "예전에 이런 길을 따라 집에 걸어갔다."],
	"verge_1": ["One of them heard me.", "한 마리가 들었다."],
	"verge_2": ["They're sitting where the notes should go.", "음표가 있어야 할 자리에 앉아 있다."],
	"verge_3": ["So that's how it goes.", "이런 노래였구나."],
	"verge_4": ["There's light at the end of the drain.", "배수관 끝에 빛이 있다."],
	"verge_sit": ["No cars. There were never any cars.", "차가 없다. 차는 한 번도 지나간 적이 없다."],
	"pool_0": ["You can hear the sea through the walls.", "벽 너머로 바다 소리가 들린다."],
	"pool_1": ["Five boats. Somebody folded them for me.", "종이배 다섯 척. 누군가 나를 위해 접어 두었다."],
	"pool_2": ["It knows which way to go.", "배는 가야 할 곳을 안다."],
	"pool_3": ["One for each thing I didn't say today.", "오늘 하지 못한 말마다 한 척씩."],
	"pool_4": ["The light goes so slowly here that you can watch it.", "이곳의 빛은 아주 천천히 져서, 지는 걸 볼 수 있다."],
	"pool_5": ["That's all of them. It's quieter now.", "이제 다 보냈다. 한결 조용하다."],
	"pool_sit": ["The water's as warm as I am.", "물이 내 체온만큼 따뜻하다."],
	"terrace_0": ["Two chairs. The tea's still hot.", "의자 두 개. 차가 아직 뜨겁다."],
	"terrace_1": ["The other cup is for whoever wakes up first.", "다른 한 잔은 먼저 깨는 사람의 것."],
	"terrace_2": ["It doesn't matter if they come.", "오지 않아도 괜찮다."],
	"terrace_3": ["I'd forgotten that evenings could be this long.", "저녁이 이렇게 길 수 있다는 걸 잊고 있었다."],
	"terrace_sit": ["The leaves land without a sound.", "잎이 소리 없이 내려앉는다."],
	"cloud_0": ["One chair. It's facing the right way.", "의자 하나. 옳은 쪽을 보고 있다."],
	"cloud_1": ["I think this is as high as sleep goes.", "잠은 여기까지 올라오나 보다."],
	"cloud_2": ["Nothing is wrong. I keep checking, and nothing is wrong.", "아무 문제도 없다. 자꾸 확인해 봐도, 아무 문제도 없다."],
	"cloud_3": ["I'd like to remember this one.", "이 꿈은 기억하고 싶다."],
	"cloud_sit": ["The floor is warm where the sun has been.", "해가 지나간 바닥이 따뜻하다."],
	# the end
	"end_0": ["That was every stop.", "모든 역을 지나왔다."],
	"end_1": ["The dreams stopped coming, after that winter.", "그 겨울 이후로, 꿈은 더 이상 오지 않았다."],
	"end_2": ["I looked for the train for years.", "몇 년 동안 그 열차를 찾았다."],
	"end_3": ["Then one night, at 3:12 AM, I read that you could learn how to get back.", "그러던 어느 날 밤, 새벽 3시 12분에, 돌아가는 법을 배울 수 있다는 글을 읽었다."],
	"end_4": ["HOW TO LUCID DREAM TONIGHT", "오늘 밤 자각몽을 꾸는 방법"],
	"end_5": ["The train still runs. Stay as long as you like.", "열차는 아직 다닙니다. 원하는 만큼 머무르세요."],
}


static func t(k: String) -> String:
	if not T.has(k):
		return k
	return T[k][1 if Keep.lang == "ko" else 0]
