// Driver 1 PC front-end. Used by scripts/lua/ui/McdFrontendScreen.lua
//
// Original screen is 640x480 with 48 pixel black bars at the top and the bottom,
// here is only 640x384 visible part: y = original y - 48

panel
{
	position 		0 0;
	size 			640 384;
	color			0 0 0 1;

	fonts
	{
		// F1 and F2: big font, normal and selected
		Big "Cooper" 30 bold
		{
			fontScale			20 20;
			textColor			0.82 0.6 0.04 1;
			textShadowColor		0 0 0 1;
			textShadowOffset	0 0;
			textShadowWeight	0.1;
		}

		BigSelected "Cooper" 30 bold
		{
			fontScale			20 20;
			textColor			0 0 0 1;
			textShadowColor		0.82 0.6 0.04 1;
			textShadowOffset	0 0;
			textShadowWeight	0.1;
		}

		// F3 and F4: small font, normal and selected
		Small "Cooper" 30 bold
		{
			fontScale			14 14;
			textColor			0.82 0.6 0.04 1;
			textShadowColor		0 0 0 1;
			textShadowOffset	0 0;
			textShadowWeight	0.1;
		}

		SmallSelected "Cooper" 30 bold
		{
			fontScale			14 14;
			textColor			0 0 0 1;
			textShadowColor		0.82 0.6 0.04 1;
			textShadowOffset	0 0;
			textShadowWeight	0.1;
		}
	}

	// everything is inside, fit to the window
	child container "screen"
	{
		position	0 0;
		size		640 384;
		align		center;
		scaling		aspect_max;

		child image "background"
		{
			path		"ui/mcd_frontend_bg";
			position	0 0;
			size		640 384;
		}

		//---------------------------------------------------------------
		// Main menu. Each item is a container with the children:
		//	normal		- shown when item is not selected (optional)
		//	selected	- shown when item is selected
		//	hit			- mouse area, not drawn

		child container "main"
		{
			position	0 0;
			size		640 384;

			child container "highscores"
			{
				size	640 384;

				child image "normal"
				{
					atlas		"ui/mcd_frontend" "flagico1";
					position	145 59;
					size		128 192;
				}

				child image "selected"
				{
					visible		0;
					atlas		"ui/mcd_frontend" "flagico2";
					position	145 59;
					size		128 192;
				}

				child container "hit"
				{
					position	148 88;
					size		72 92;
				}
			}

			child container "undercover"
			{
				size	640 384;

				child image "normal"
				{
					atlas		"ui/mcd_frontend" "tanrico1";
					position	215 21;
					size		208 192;
				}

				child image "selected"
				{
					visible		0;
					atlas		"ui/mcd_frontend" "tanrico2";
					position	215 21;
					size		208 192;
				}

				child container "hit"
				{
					position	225 25;
					size		145 148;
				}
			}

			child container "carchases"
			{
				size	640 384;

				child image "normal"
				{
					atlas		"ui/mcd_frontend" "rushico1";
					position	366 84;
					size		92 92;
				}

				child image "selected"
				{
					visible		0;
					atlas		"ui/mcd_frontend" "rushico2";
					position	366 84;
					size		92 92;
				}

				child container "hit"
				{
					position	372 90;
					size		76 60;
				}
			}

			child container "training"
			{
				size	640 384;

				child image "normal"
				{
					atlas		"ui/mcd_frontend" "coneico1";
					position	402 141;
					size		92 96;
				}

				child image "selected"
				{
					visible		0;
					atlas		"ui/mcd_frontend" "coneico2";
					position	402 141;
					size		92 96;
				}

				child container "hit"
				{
					position	412 146;
					size		80 82;
				}
			}

			child container "drivinggames"
			{
				size	640 384;

				child image "normal"
				{
					atlas		"ui/mcd_frontend" "tyreico1";
					position	310 212;
					size		256 192;
				}

				child image "selected"
				{
					visible		0;
					atlas		"ui/mcd_frontend" "tyreico2";
					position	310 212;
					size		256 192;
				}

				child container "hit"
				{
					position	345 285;
					size		212 70;
				}
			}

			child container "cheats"
			{
				size	640 384;

				child image "normal"
				{
					atlas		"ui/mcd_frontend" "pcarico1";
					position	304 170;
					size		192 136;
				}

				child image "selected"
				{
					visible		0;
					atlas		"ui/mcd_frontend" "pcarico2";
					position	304 170;
					size		192 136;
				}

				child container "hit"
				{
					position	328 176;
					size		154 108;
				}
			}

			child container "takearide"
			{
				size	640 384;

				child image "normal"
				{
					atlas		"ui/mcd_frontend" "mcarico1";
					position	109 145;
					size		256 224;
				}

				child image "selected"
				{
					visible		0;
					atlas		"ui/mcd_frontend" "mcarico2";
					position	109 145;
					size		256 224;
				}

				// lower part of the car
				child container "hit"
				{
					position	118 240;
					size		210 80;
				}
			}

			// the same car with the hood open, has no "normal"
			child container "options"
			{
				size	640 384;

				child image "selected"
				{
					visible		0;
					atlas		"ui/mcd_frontend" "mcarico3";
					position	109 145;
					size		256 224;
				}

				// the hood
				child container "hit"
				{
					position	145 180;
					size		180 60;
				}
			}

			child label "itemName"
			{
				position	0 347;
				size		640 34;
				font		BigSelected;
				textAlign	hcenter;
			}
		}

		//---------------------------------------------------------------
		// Sub-menus. Rows are added to "Menu" by the script

		child container "list"
		{
			visible		0;
			position	0 0;
			size		640 384;

			child label "title"
			{
				position	40 102;
				size		600 34;
				font		Big;
			}

			child container "Menu"
			{
				position	0 0;
				size		640 384;
				clipChilds	0;
			}
		}

		//---------------------------------------------------------------
		// Car selection, resources/ui_partial/mcd_frontend_cars.res is scaled to this size (4:3)

		child container "cars"
		{
			position	176 56;
			size		464 348;
			clipChilds	0;
		}

		//---------------------------------------------------------------
		// Quit question, shown over the main menu

		child container "quit"
		{
			visible		0;
			position	0 0;
			size		640 384;

			child label "cancel"
			{
				position	30 187;
				size		300 34;
				label		"#MCD_FE_CANCEL";
				font		Big;
				textAlign	right;
			}

			child label "quit"
			{
				position	345 187;
				size		295 34;
				label		"#MCD_FE_QUIT";
				font		Big;
				textAlign	left;
			}
		}

		//---------------------------------------------------------------
		// Screen transition, the script changes the height (0 - 192)

		child panel "shutterTop"
		{
			position	0 0;
			size		640 192;
			align		top left;
			color		0 0 0 1;
		}

		child panel "shutterBottom"
		{
			position	0 0;
			size		640 192;
			align		bottom left;
			color		0 0 0 1;
		}
	}
}
