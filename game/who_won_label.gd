extends Label

func make_winner_text():
	if Global.draw_occurred:
		text = "Draw"
	else:
		if Global.p1_won:
			if (Global.p1_captures - Global.p2_captures) == 1:
				text = "Black won by " + str(Global.p1_captures - Global.p2_captures) + " capture."
			else:
				text = "Black won by " + str(Global.p1_captures - Global.p2_captures) + " captures."
		else:
			if (Global.p2_captures - Global.p1_captures) == 1:
				text = "White won by " + str(Global.p2_captures - Global.p1_captures) + " capture."
			else:
				text = "White won by " + str(Global.p2_captures - Global.p1_captures) + " captures."
