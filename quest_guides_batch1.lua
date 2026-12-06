-- First reference-reviewed missing-guide batch. Completion remains evidence-driven.
return {
 ["80:12"]={
  name="The Brugaire Consortium", category="San d'Oria",reward_summary="Lauan Shield",
  source={url="https://www.bg-wiki.com/ffxi/The_Brugaire_Consortium",checked="2026-10-21",confidence="Reference-verified; PhoenixXI live detection untested"},
  prerequisites={"San d'Oria fame level 1"},
  warnings={"Carry one parcel at a time; return to Fontoumant for each new parcel.","The quest journal must confirm completion independently of manual checkboxes."},
  steps={
   {id="accept",title="Speak with Fontoumant",zone="Port San d'Oria",where="Fontoumant (H-9)",text="Accept the consortium parcel-delivery request.",complete_when="Quest accepted."},
   {id="magic",title="Deliver Magic Shop Parcel",zone="Port San d'Oria",where="Regine (J-8)",text="Take the Magic Shop Parcel to Regine. Return to Fontoumant for another parcel.",complete_when="Regine accepts the parcel."},
   {id="auction",title="Deliver Auction Parcel",zone="Port San d'Oria",where="Apstaule (H-10), upstairs",text="Take the Auction Parcel to Apstaule. Return to Fontoumant for another parcel.",complete_when="Apstaule accepts the parcel."},
   {id="pub",title="Deliver Pub Parcel",zone="Port San d'Oria",where="Thierride (G-7)",text="Take the Pub Parcel to Thierride.",complete_when="Thierride accepts the parcel."},
   {id="reward",title="Return for reward",zone="Port San d'Oria",where="Fontoumant (H-9)",text="Speak with Fontoumant after all three deliveries and receive the Lauan Shield.",complete_when="Reward received and quest completed."},
  },
 }
}
