"""Optional: render static sample-data chart from the SQL CSV exports."""
from pathlib import Path
import csv
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter
BASE=Path(__file__).resolve().parent
def load(name):
    with (BASE/name).open(newline="") as f: return list(csv.DictReader(f))
annual=load("02_annual_funding.csv")
sector=load("03_sector_rankings.csv")
plt.rcParams.update({"font.family":"DejaVu Sans","font.size":11,"axes.spines.top":False,"axes.spines.right":False,"text.color":"#18344C","axes.labelcolor":"#18344C"})
fig,(a,b)=plt.subplots(1,2,figsize=(12,4.8),gridspec_kw={"width_ratios":[1.1,1]})
years=[r["funding_year"] for r in annual]; values=[int(r["disclosed_funding_usd"] or 0)/1e6 for r in annual]
a.bar(years,values,color="#285F83")
a.set_title("Disclosed funding by year",loc="left",fontweight="bold")
a.set_ylabel("USD millions");a.grid(axis="y",alpha=.2);a.set_axisbelow(True)
rows=sorted(sector,key=lambda x:int(x["disclosed_funding_usd"] or 0))
b.barh([x["sector"].title() for x in rows],[int(x["disclosed_funding_usd"] or 0)/1e6 for x in rows],color="#398375")
b.set_title("Disclosed funding by sector",loc="left",fontweight="bold");b.set_xlabel("USD millions")
b.grid(axis="x",alpha=.2);b.set_axisbelow(True)
fig.suptitle("Venture capital analytics | Synthetic demonstration",fontsize=17,fontweight="bold",x=.06,ha="left")
fig.text(.06,.015,"Fictional companies and transactions; excludes undisclosed funding amounts. Not market evidence.",fontsize=10)
fig.tight_layout(rect=(0,.055,1,.91));fig.savefig(BASE/"Demo_Funding_Overview.png",dpi=160,bbox_inches="tight");plt.close(fig)
