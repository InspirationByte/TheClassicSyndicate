// Car selection of the Driver 1 front-end. It is the car selection of the game:
// pages with the car pictures are resources/ui_partial/menu_cars_page.res, made for 640x480.
// Everything is scaled to the size of "cars" in resources/ui_mcd_frontend.res

position	0 0;
size		640 480;
clipChilds	0;
font		Small;

child label "page_info"
{
	position	-120 30;
	size		100 20;
	align		bottom hcenter;
	font		Small;
	textAlign	hcenter;
}

child label "total_cars"
{
	position	100 30;
	size		170 20;
	align		bottom hcenter;
	font		Small;
	label		"#MENU_CARSELECTION_COUNT";

	child label "total_cars_count"
	{
		position	120 0;
		size		60 20;
		font		Small;
	}
}

// picture of the current car in the Take A Ride menu of the game, not used here
child image "carselection_img"
{
	visible		0;
	path		"ui/vehicles/unknown_vehicle";
	size		400 300;
}
