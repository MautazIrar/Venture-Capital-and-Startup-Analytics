"""Run the named SQL statements and export results. Standard library only."""
import argparse,csv,re,sqlite3
from pathlib import Path
BASE=Path(__file__).resolve().parent
def named_queries(path):
    parts=re.split(r"^-- name: ([a-zA-Z0-9_]+)\s*$",path.read_text(),flags=re.M)
    return [(parts[i],parts[i+1].strip()) for i in range(1,len(parts),2)]
def main():
    p=argparse.ArgumentParser()
    p.add_argument("--database",type=Path,default=BASE/"venture_demo.sqlite")
    p.add_argument("--out",type=Path,default=BASE)
    args=p.parse_args()
    if not args.database.is_file():raise SystemExit("Database not found. Run generate_demo.py first.")
    args.out.mkdir(parents=True,exist_ok=True)
    with sqlite3.connect(args.database.resolve().as_uri()+"?mode=ro",uri=True) as c:
        c.execute("PRAGMA foreign_keys=ON")
        if c.execute("PRAGMA foreign_key_check").fetchall():raise SystemExit("Foreign key validation failed")
        checks=[]
        for name,sql in named_queries(BASE/"quality_checks.sql"):
            count=c.execute(sql).fetchone()[0]
            checks.append((name,count,"PASS" if count==0 else "FAIL"))
        checks.append(("foreign_key_check",0,"PASS"))
        with (args.out/"quality_checks.csv").open("w",newline="") as f:
            w=csv.writer(f);w.writerow(["check","violations","status"]);w.writerows(checks)
        if any(x[1] for x in checks):raise SystemExit("Validation failed (see quality_checks.csv)")
        for name,sql in named_queries(BASE/"analysis.sql"):
            cur=c.execute(sql)
            with (args.out/(name+".csv")).open("w",newline="") as f:
                w=csv.writer(f);w.writerow([x[0] for x in cur.description]);w.writerows(cur)
        print(f"{len(checks)} validation checks passed; {len(named_queries(BASE/'analysis.sql'))} analysis queries exported.")
if __name__=="__main__":main()
