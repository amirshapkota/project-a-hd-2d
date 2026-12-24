class_name RenderFeatures
## Answers which rendering features the running renderer supports.
## PC and phone builds use the Mobile renderer; the web export always runs on
## the Compatibility renderer, which lacks some effects. Check here instead of
## testing the platform, so a feature switches back on by itself if a future
## renderer supports it.


static func is_compatibility() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


## Depth-of-field blur needs the Forward+ or Mobile renderer.
static func supports_dof() -> bool:
	return not is_compatibility()
