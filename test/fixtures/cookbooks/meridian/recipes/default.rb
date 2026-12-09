meridian_repo_credentials = chef_vault_item('meridian_credentials', 'repo')
yum_repository 'meridian' do
  description 'Meridian for Red Hat Enterprise Linux and CentOS'
  baseurl 'https://meridian.opennms.com/packages/2026/stable/rhel10'
  username meridian_repo_credentials['username']
  password meridian_repo_credentials['password']
  gpgkey 'http://yum.opennms.org/OPENNMS-GPG-KEY'
  sensitive true
end
include_recipe 'opennms::default'
