# The IP of the local-dev container. This can be different across machines. The
# current IP will be passed as an argument to this script.
#
CLIENT_LOCATION_IP_ADDRESS = ARGV[0]
CLIENT_LOCATION_IP_ADDRESS_VALID = ARGV[1]
CLIENT_LOCATION_IP_ADDRESS_FUTURE = ARGV[2]
CLIENT_LOCATION_IP_ADDRESS_EXPIRED = ARGV[3]

puts "Configuring admin and using RADIUS server IP '#{CLIENT_LOCATION_IP_ADDRESS}' for location traffic."
puts "Configuring admin and using RADIUS server IP '#{CLIENT_LOCATION_IP_ADDRESS_VALID}' for location traffic."
puts "Configuring admin and using RADIUS server IP '#{CLIENT_LOCATION_IP_ADDRESS_FUTURE}' for location traffic."
puts "Configuring admin and using RADIUS server IP '#{CLIENT_LOCATION_IP_ADDRESS_EXPIRED}' for location traffic."

if User.where(email: 'admin@example.com').present?
  puts "Set up has been run already."
  return
end

user = User.new({
  name: 'Joe Admin',
  email: 'admin@example.com',
  password: 'tagged-amount-gotcha',
  password_confirmation: 'tagged-amount-gotcha',
  is_super_admin: true
})
user.confirm
user.save

user2 = User.new({
  name: 'Tina Admin',
  email: 'admin+tina@example.com',
  password: 'tagged-amount-gotcha',
  password_confirmation: 'tagged-amount-gotcha',
  is_super_admin: true
})
user2.confirm
user2.save

org = Organisation.new({
 name: 'Civil Aviation Authority',
 service_email: 'admin+civil@example.com',
 cba_enabled: true
})
org.save

memb = org.memberships.create(user: user)
memb.confirm!
memb.save

memb = org.memberships.create(user: user2)
memb.confirm!
memb.save

mou1 = Mou.create!(name:'Joe Admin', email_address: 'admin@example.com', job_role: 'Sys Admin', organisation: org, user: user, version: Mou.latest_known_version)
loc1 = Location.create!(address: 'Upper Street, Islington', postcode: 'N1 2XF', organisation: org)

# 1970-01-01 to bypass the admin 10 day restriction to see the "view traffic" option for the site:
ips1 = Ip.create!(address: CLIENT_LOCATION_IP_ADDRESS, location: loc1, created_at: '1970-01-01')

# ------------ Orgs for CBA ---------------

# set org name allow list
[
  "Valid CBA Organisation",
  "Expired CBA Organisation",
  "Future CBA Organisation",
].each do |org_name|
  CustomOrganisationName.create!(name: org_name)
end


cbaUser1 = User.new({
  name: 'Jack Admin',
  email: 'admin+jack@example.com',
  password: 'tagged-amount-gotcha',
  password_confirmation: 'tagged-amount-gotcha',
  is_super_admin: true
})
cbaUser1.confirm
cbaUser1.save

# ------------------------- Valid CBA Organisation ----------------------------------

cbaOrg1 = Organisation.create!(
  name: "Valid CBA Organisation",
  service_email: "admin@valid.com",
  cba_enabled: true
)

cbaLoc1 = Location.create!(
  organisation: cbaOrg1,
  address: "70 Whitehall",
  postcode: "SW1A 2AS"
)

cbaMou1 = Mou.create!(
  name: 'Jack Admin',
  email_address: 'admin@valid.com',
  job_role: 'Sys Admin',
  organisation: cbaOrg1,
  user: cbaUser1,
  version: Mou.latest_known_version
)

cbaIp1 = Ip.create!(
  location: cbaLoc1,
  address: CLIENT_LOCATION_IP_ADDRESS_VALID,
  created_at: '1970-01-01'
)

CertificateForm.new(
  name: "Valid Root Cert",
  organisation: cbaOrg1,
  file: File.open("/app/fake-s3/certs-bucket/valid_rootcert.pem")
).save or raise "valid root failed"

CertificateForm.new(
  name: "Valid Intermediate Cert",
  organisation: cbaOrg1,
  file: File.open("/app/fake-s3/certs-bucket/valid_intermediate.pem")
).save or raise "valid intermediate failed"

# ------------------------- Expired CBA Organisation ----------------------------------

cbaOrg2 = Organisation.create!(
  name: "Expired CBA Organisation",
  service_email: "admin@expired.com",
  cba_enabled: true
)

cbaLoc2 = Location.create!(
  organisation: cbaOrg2,
  address: "1 Horseguards",
  postcode: "SW1A 2AS"
)

cbaMou2 = Mou.create!(
  name: 'Jack Admin',
  email_address: 'admin@expired.com',
  job_role: 'Sys Admin',
  organisation: cbaOrg2,
  user: cbaUser1,
  version: Mou.latest_known_version
)

cbaIp2 = Ip.create!(
  location: cbaLoc2,
  address: CLIENT_LOCATION_IP_ADDRESS_EXPIRED,
  created_at: '1970-01-01'
)

CertificateForm.new(
  name: "Expired Root Cert",
  organisation: cbaOrg2,
  file: File.open("/app/fake-s3/certs-bucket/expired_rootcert.pem")
).save or raise "expired root failed"

CertificateForm.new(
  name: "Expired Intermediate Cert",
  organisation: cbaOrg2,
  file: File.open("/app/fake-s3/certs-bucket/expired_intermediate.pem")
).save or raise "expired intermediate failed"

# ------------------------- Future CBA Organisation ----------------------------------

cbaOrg3 = Organisation.create!(
  name: "Future CBA Organisation",
  service_email: "admin@future.com",
  cba_enabled: true
)

cbaLoc3 = Location.create!(
  organisation: cbaOrg3,
  address: "10 Baker Street",
  postcode: "SW1A 2AS"
)

cbaMou3 = Mou.create!(
  name: 'Jack Admin',
  email_address: 'admin@future.com',
  job_role: 'Sys Admin',
  organisation: cbaOrg3,
  user: cbaUser1,
  version: Mou.latest_known_version
)

cbaIp3 = Ip.create!(
  location: cbaLoc3,
  address: CLIENT_LOCATION_IP_ADDRESS_FUTURE,
  created_at: '1970-01-01'
)

CertificateForm.new(
  name: "Future Root Cert",
  organisation: cbaOrg3,
  file: File.open("/app/fake-s3/certs-bucket/future_rootcert.pem")
).save or raise "future root failed"

CertificateForm.new(
  name: "Future Intermediate Cert",
  organisation: cbaOrg3,
  file: File.open("/app/fake-s3/certs-bucket/future_intermediate.pem")
).save or raise "future intermediate failed"


