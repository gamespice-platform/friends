extends RefCounted

## The stand-in backends friends_selftest.gd posts through.


## A local backend that remembers every post and can answer with a different lifetime.
class CountingBackend:
	extends GSFriendsBackendLocal
	var posts: Array = []
	var ttl_override: int = 0

	func post_presence(body: Dictionary) -> GSResult:
		posts.append(body.duplicate())
		var res := hub.post_presence(user_id, body, app_id, app_name)
		if res.ok and ttl_override > 0:
			return GSResult.success({"ttlSec": ttl_override})
		return res


class SlowBackend:
	extends GSFriendsBackendLocal
	signal release
	var posts: Array = []
	var landed: Array = []

	func post_presence(body: Dictionary) -> GSResult:
		posts.append(body.duplicate())
		await release
		landed.append(body["status"])
		return hub.post_presence(user_id, body, app_id, app_name)


## A backend whose presence posts fail until `down` is cleared.
class DownBackend:
	extends CountingBackend
	var down: bool = true

	func post_presence(body: Dictionary) -> GSResult:
		if down:
			posts.append(body.duplicate())
			return GSResult.fail(GSError.CODE_STATE, "down")
		return super(body)


## A backend whose first friends list is read at once and answered on `release`.
class SlowListBackend:
	extends GSFriendsBackendLocal
	signal release
	var hold: bool = true

	func friends() -> GSResult:
		var res: GSResult = await super()
		if hold:
			hold = false
			await release
		return res
