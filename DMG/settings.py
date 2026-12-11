# dmgbuild settings for the WhiskerBar installer (used by make-dmg.sh).
# dmgbuild writes the window layout straight into the disk image, so Finder is never involved.
import os.path

app = defines.get('app', 'build/WhiskerBar.app')       # passed with -D app=...
appname = os.path.basename(app)

format = 'UDZO'
files = [app]
symlinks = {'Applications': '/Applications'}

icon = defines.get('icon', None)                        # volume icon
background = defines.get('background', None)            # black background with arrow and cat

# 660 x 400 content + title bar. The background image is a little taller than the window,
# so a slightly different title bar height never shows a white strip.
window_rect = ((200, 120), (660, 428))
default_view = 'icon-view'
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
arrange_by = None
icon_size = 112
text_size = 12
label_pos = 'bottom'
icon_locations = {
    appname: (170, 175),
    'Applications': (490, 175),
}
