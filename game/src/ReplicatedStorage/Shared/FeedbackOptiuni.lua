-- Ce poate alege un copil în ecranul de feedback (UI/Feedback). Serverul
-- (Services/FeedbackService) acceptă doar ce e aici. Textele de la NuAPlacut sunt și în
-- tabul Rezumat din tabelul Google, unde se numără: dacă schimbi unul, schimbă-l și acolo.

return {
	-- Jocurile care se notează de la 1 la 5 (Id = cheia trimisă la server)
	Jocuri = {
		{ Id = "ScanLab", Nume = "Scan Lab" },
		{ Id = "BrainGym", Nume = "Brain Gym" },
		{ Id = "BalancePark", Nume = "Balance Park" },
		{ Id = "PrecisionTrack", Nume = "Precision Track" },
		{ Id = "ShieldBase", Nume = "Shield Base" },
	},
	-- Variantele de la „Ce nu ți-a plăcut?”
	NuAPlacut = {
		{ Id = "PreaGreu", Text = "Prea greu" },
		{ Id = "NuAmInteles", Text = "N-am înțeles ce trebuie să fac" },
		{ Id = "PreaLung", Text = "Prea lung" },
		{ Id = "NuMergea", Text = "Ceva nu mergea" },
		{ Id = "Plictisitor", Text = "Plictisitor" },
		{ Id = "Aspect", Text = "Nu mi-a plăcut cum arată" },
	},
	MaxCaractere = 200,
}
