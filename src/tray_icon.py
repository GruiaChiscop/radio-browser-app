import wx
import wx.adv


def make_app_icon() -> wx.Icon:
    size = 32
    bmp = wx.Bitmap(size, size)
    dc = wx.MemoryDC(bmp)
    dc.SetBackground(wx.Brush(wx.Colour(30, 90, 160)))
    dc.Clear()
    dc.SetTextForeground(wx.WHITE)
    dc.SetFont(wx.Font(16, wx.FONTFAMILY_SWISS, wx.FONTSTYLE_NORMAL, wx.FONTWEIGHT_BOLD))
    w, h = dc.GetTextExtent("R")
    dc.DrawText("R", (size - w) // 2, (size - h) // 2)
    dc.SelectObject(wx.NullBitmap)
    icon = wx.Icon()
    icon.CopyFromBitmap(bmp)
    return icon


class RadioTrayIcon(wx.adv.TaskBarIcon):
    def __init__(self, frame, icon: wx.Icon):
        super().__init__()
        self.frame = frame
        self.icon = icon
        # Fixed IDs bound once, so reopening the menu never stacks handlers
        self.id_show = wx.NewIdRef()
        self.id_play_stop = wx.NewIdRef()
        self.id_mute = wx.NewIdRef()
        self.id_sleep = wx.NewIdRef()
        self.id_exit = wx.NewIdRef()

        self.Bind(wx.EVT_MENU, lambda e: self.frame.toggle_window(), id=self.id_show)
        self.Bind(wx.EVT_MENU, lambda e: self.frame.tray_play_stop(), id=self.id_play_stop)
        self.Bind(wx.EVT_MENU, lambda e: self.frame.on_mute_toggle(None), id=self.id_mute)
        self.Bind(wx.EVT_MENU, lambda e: self.frame.on_sleep_timer(None), id=self.id_sleep)
        self.Bind(wx.EVT_MENU, lambda e: self.frame.on_exit(None), id=self.id_exit)
        self.Bind(wx.adv.EVT_TASKBAR_LEFT_UP, lambda e: self.frame.show_from_tray())
        self.Bind(wx.adv.EVT_TASKBAR_LEFT_DCLICK, lambda e: self.frame.show_from_tray())

        self.set_tooltip("Radio Browser Player")

    def set_tooltip(self, text: str):
        # Windows truncates tray tooltips at 127 characters
        self.SetIcon(self.icon, text[:127])

    def CreatePopupMenu(self):
        f = self.frame
        menu = wx.Menu()
        menu.Append(self.id_show, "Hide window" if f.IsShown() else "Show window")
        menu.AppendSeparator()

        if f.is_playing and f.current_station:
            info = f.current_station.name
            if f._current_title:
                info = f"{f._current_title} — {info}"
            now = menu.Append(wx.ID_ANY, f"Now playing: {info}"[:100])
            now.Enable(False)
            menu.Append(self.id_play_stop, "Stop")
        elif f.current_station:
            menu.Append(self.id_play_stop, f"Play {f.current_station.name}"[:100])

        menu.Append(self.id_mute, "Unmute" if f.is_muted else "Mute")
        menu.Append(self.id_sleep, "Sleep Timer...")
        menu.AppendSeparator()
        menu.Append(self.id_exit, "Exit")
        return menu
