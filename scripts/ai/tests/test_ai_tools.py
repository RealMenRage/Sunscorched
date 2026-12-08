import json
import pathlib
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import affected_tests  # noqa: E402
import repo_map  # noqa: E402
import token_report  # noqa: E402


class RepoMapTest(unittest.TestCase):
    def test_go_symbols_and_imports(self):
        src = 'package x\n\nimport (\n\t"context"\n\t"github.com/heroiclabs/nakama-common/runtime"\n)\n\ntype Battle struct{}\n\nfunc (b *Battle) Resolve() {}\nfunc InitModule() {}\n'
        syms, deps = repo_map.parse("backend/nakama/features/combat/sim.go", src)
        self.assertEqual([s[1] for s in syms], ["Battle", "Resolve", "InitModule"])
        self.assertIn("github.com/heroiclabs/nakama-common/runtime", deps)

    def test_gdscript(self):
        src = 'class_name PoolManager\nextends Node\nsignal drained\nconst MAX := 500\nfunc acquire() -> Node:\n\tvar s = preload("res://core/bullet.tscn")\n'
        syms, deps = repo_map.parse("client/core/pool_manager.gd", src)
        self.assertEqual([s[1] for s in syms], ["PoolManager", "drained", "MAX", "acquire"])
        self.assertEqual(deps, ["client/core/bullet.tscn"])

    def test_terraform(self):
        src = 'module "rds" {\n  source = "../../modules/rds"\n}\nresource "aws_db_instance" "primary" {}\n'
        syms, deps = repo_map.parse("infra/terraform/envs/staging/main.tf", src)
        self.assertEqual([s[1] for s in syms], ["rds", "aws_db_instance.primary"])
        self.assertEqual(deps, ["infra/terraform/modules/rds"])


class AffectedTest(unittest.TestCase):
    def test_feature_substitution(self):
        rules = [{"prefix": "backend/services/", "run": ["cd backend/services/{feature} && go test ./..."]}]
        cmds = affected_tests.affected(["backend/services/giftcode/redeem.go"], rules)
        self.assertEqual(cmds, ["cd backend/services/giftcode && go test ./..."])

    def test_no_feature_skips_templated(self):
        rules = [{"prefix": "backend/services/", "run": ["go test {feature}"]}]
        self.assertEqual(affected_tests.affected(["backend/services/README.md"], rules), [])


class TokenReportTest(unittest.TestCase):
    def test_dedup_and_sum(self):
        lines = [
            {"type": "user", "timestamp": "2026-12-08T21:00:00Z", "message": {"role": "user"}},
            {"type": "assistant", "message": {"id": "m1", "model": "claude-opus-5-5", "usage": {"input_tokens": 10, "cache_creation_input_tokens": 100, "cache_read_input_tokens": 0, "output_tokens": 50}}},
            {"type": "assistant", "message": {"id": "m1", "model": "claude-opus-5-5", "usage": {"input_tokens": 10, "cache_creation_input_tokens": 100, "cache_read_input_tokens": 0, "output_tokens": 50}}},
            {"type": "assistant", "message": {"id": "m2", "model": "claude-opus-5-5", "usage": {"input_tokens": 5, "cache_creation_input_tokens": 0, "cache_read_input_tokens": 100, "output_tokens": 20}}},
        ]
        with tempfile.TemporaryDirectory() as d:
            p = pathlib.Path(d) / "abc.jsonl"
            p.write_text("\n".join(json.dumps(x) for x in lines))
            r = token_report.summarize(p)
        self.assertEqual((r["turns"], r["input"], r["cache_write"], r["cache_read"], r["output"]), (2, 15, 100, 100, 70))
        self.assertEqual(r["cache_hit_pct"], 46.5)


if __name__ == "__main__":
    unittest.main()
