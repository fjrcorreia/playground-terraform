# Sourced only after playground.sh has checked the account and backend.
fail() { echo "Verification failed: $*" >&2; exit 1; }

for object in bootstrap/terraform.tfstate "$key"; do
  metadata=$(aws s3api head-object --bucket "$bucket" --key "$object" \
    --expected-bucket-owner "$account" --output json)
  jq -e '.ContentLength > 0 and .ServerSideEncryption == "AES256" and
    (.VersionId | type == "string" and length > 0 and . != "null")' \
    <<< "$metadata" >/dev/null || fail "Check encryption and version of $object"
  echo "Encrypted state $object (version $(jq -r .VersionId <<< "$metadata"))"
done

# These tags belong to this playground. Count detached gateways as well.
network_ids() {
  aws ec2 "$1" --region "$AWS_REGION" --filters \
    Name=tag:Project,Values=playground-terraform \
    Name=tag:Environment,Values=playground \
    --query "$2" --output json | jq -ce 'select(type == "array") | sort'
}

vpcs=$(network_ids describe-vpcs 'Vpcs[].VpcId')
gateways=$(network_ids describe-internet-gateways 'InternetGateways[].InternetGatewayId')
echo "Tagged VPCs $vpcs, internet gateways $gateways"
addresses=$(terraform state list)

if [[ "$1" == verify-down ]]; then
  [[ -z "$addresses" ]] || fail "Playground state still tracks resources: $addresses"
  [[ "$vpcs" == '[]' && "$gateways" == '[]' ]] ||
    fail "Tagged network resources remain. Recheck after AWS finishes propagating changes."
  clusters=$(aws eks list-clusters --output json)
  jq -e '.clusters | type == "array" and index("playground") == null' <<< "$clusters" >/dev/null ||
    fail "Check for remaining playground cluster"
  roles=$(aws iam list-roles --query 'Roles[].RoleName' --output json)
  jq -e 'type == "array" and all(.[]; . != "playground-eks-cluster" and . != "playground-eks-worker")' \
    <<< "$roles" >/dev/null || fail "Check for remaining playground IAM roles"
  echo "State empty. No tagged network, playground cluster or playground roles found."
  exit 0
fi

network=$(terraform output -json network)
vpc=$(jq -er '.vpc_id | select(startswith("vpc-"))' <<< "$network")
[[ "$vpcs" == "[\"$vpc\"]" ]] || fail "Expected only $vpc"
[[ "$(jq length <<< "$gateways")" == 1 ]] || fail "Expected one internet gateway"
subnets=$(aws ec2 describe-subnets --region "$AWS_REGION" \
  --filters "Name=vpc-id,Values=$vpc" --output json)
jq -e --argjson expected "$network" '
  .Subnets | length == 4 and
  (map(.SubnetId) | sort) == (($expected.public_subnet_ids + $expected.private_subnet_ids) | sort) and
  (map(.AvailabilityZoneId) | unique | length) == 2 and
  all(.[]; . as $s | .State == "available" and
    .MapPublicIpOnLaunch == (($expected.public_subnet_ids | index($s.SubnetId)) != null))
' <<< "$subnets" >/dev/null || fail "Check subnet IDs, zones, availability and public IP settings"

cluster=$(aws eks describe-cluster --name playground --output json)
jq -e --arg vpc "$vpc" '.cluster | .status == "ACTIVE" and
  (.resourcesVpcConfig | .vpcId == $vpc and .endpointPrivateAccess and
   .endpointPublicAccess and (.publicAccessCidrs | length == 1 and (.[0] | endswith("/32"))))' \
  <<< "$cluster" >/dev/null || fail "Check cluster status, VPC and endpoint access"
group=$(aws eks describe-nodegroup --cluster-name playground --nodegroup-name workers --output json)
jq -e '.nodegroup | .status == "ACTIVE" and .scalingConfig.desiredSize == 1' \
  <<< "$group" >/dev/null || fail "Check the workers node group"

# A normal plan exits 0 even with drift. Require the no-change exit code.
if terraform plan -input=false -lock-timeout=60s -detailed-exitcode; then
  echo "Live network and EKS configuration match the playground configuration."
else
  rc=$?
  if [[ "$rc" == 2 ]]; then fail "Terraform proposed changes. Review the plan above."; fi
  exit "$rc"
fi
