let
  secretNames = [
    "root-password"
    "user-password"
    "matman-password"
    "guest-password"
    "serverdotfiles-github-credentials"
    "musicbot"
    "matrix-livekit-key"
    "matrix-registration-shared-secret"
    "onlyoffice-nonce"
    "onlyoffice-jwt"
    "familytree-jwt"
    "mcp-password"
    "gramps-mcp-password"
    "quartus-license"
  ];

  hostKey = "age1pq17jy6l9pzcczvcpjgegs2rwztwgz3a2mny8m4qn9d03lyn94g6vqknch6rcw3hq99s9gs6wa2x2ep86tq4fq4pnc9adx0qjt8ws5rcvtqq45lxangyxrkldrm68j5dzzhdfkmptf974w78lqrl2yqk4azclzvkrnl8pjehp30u0q55v8hwc8werm97ds2awdq3xgcx6w5p9qerym5md0v07z0aes9x5fy3qfwgrvxnxxe6u6r9438f2fypf7zcsqw6jrqu7e87x46fpa8wh0gjxfg7gzucwzlvv5rzwp98r0p9y8m7jhfp2g300ss7yucgaelc029twdc9z50kwxfffd4r34srx75efc4pscqnk6f8nt5v5r5twyfe3py05e0rfye4e86j0r9s49nsf4lpxylg9e46e42pdvk9gq4aw6jvv3g4yu4e8jy3t7eyar0vpll7fg05z5jhfcc9z5ndph0q29xzykfll9c7tq8pjhq908reqw7adaupxsq6aausx3vf27xjssvzvy8zxnmn83kdr2c33qyzcj5qevmrf6euk6rjaqlex22yvy9uam5evrvl4kg0va92mh6ujvprqjyheaggrwj0m5e3djl2pvwseuzv57g29uve2hm5jjfz4zag65yygd337eprl0gtrpnpq3k5erqje4nvua3zrzrw5gjswfq639k573hqd8n95mfskz5exctuu5g6lgjv2yx0specwxzl3zhwcmc0r5fdt92eewtyzx4eq4gmdpukkncsck2zpcyt3wljvshwzygctpzd64kqeszq4xw3v46nugq3x9f88uycas4sw8lmyd7tnrpg8s3y7j4yhk5830zz4lnd8q74ydfcr482tzvr23w77n7n6m0wpnh2h8rrwgfgsjk2xskavxra44ft4d9f5ta2r68j26dhku3wnenc3l3nsmu8fdaezpy3l9c78cj58hg9jluqfej29et6vmz3tpknygpq8r0suk3j2s2mwqktqyh76tk5ag3825n7pjevqe63pe5sf4czrqt8whjv3gn5xkvgxnjst4xt0dks49zzyyg9q3kn3jgfk4mwm7rgl6rhqgh6a9qnxq2sejeg8fk4jpl7u3v099fekm3pa9mzk5e0v8c792u3w5k08g3rgnp8uq8jc2cuphr8kpx40s9zf78e5y0rtwnkam9r2eyjafzud5t23pzkmjr54phfycajzy2sa2psz6ph3zt8z0daedwjzmjqzev3rrjdx9pkr8t42acfg4e0j6nk8dkclp97yluw42qutyj07fpcu8wy0p99xeyp0qss8fswl7z2clkdw2cld2km29pda4s0nqxdc7kj8d08j3l9p44khrhqj7eexyznjshy28a5d4sea69r023rtp30y2amyskzcfjmfec84zqkafy5pr2dv3hskmsufvyy4fj8qxhexk6x7kxcv7zk4a32kn52ltp0vk5uqq9tzj0jpzzekdjz99l5c3szpa743sa2tr4ewgyttmspf9c68yse756mmus2psjcjj4swwrc4dxysrfp0ztq5wx064lnd7al3plgvgw9kgtya943860qey7rjhuqw5jcug3l6wgc8mzcyz95fdh8ae55kqmwqd6dcreyesfa3gza2nu9atseyn82ujrg7a4sc242a440f3p6flrdn4pwyw7v2z3zv22fe4ycltnkss9xecc4z2yckufa7d63fy529vzsdk9r250c34decaf93vjxkfe4879spd9ksr04kqv27a6vflfyxwp0xgcx3agfatzjmku8vsctz5pqwjwpaz8c99qag62w95wsxd6qe2qza8q9xahsalfa0u9hkk68yglzwmvkvkpjgy7aaknpfezf7pz2ju4ca9pztfujq0srt2s36vnrm3drkwrkcsjsdenuyh24dvd3pl4ry6k82n3";

  mkSecret = name: {
    name = "secrets/${name}.age";
    value = {
      publicKeys = [ hostKey ];
      armor = true;
    };
  };

  mkTorSecret = service: {
    name = "secrets/tor-${service}.age";
    value = {
      publicKeys = [ hostKey ];
      armor = true;
    };
  };

  torSecrets = builtins.concatMap (service: [ (mkTorSecret service) ]) [
    "files"
    "ssh"
  ];
  secrets = builtins.listToAttrs ((map mkSecret secretNames) ++ torSecrets);
in
secrets
