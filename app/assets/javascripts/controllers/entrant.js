angular.module('integrate', []).controller('EntrantController', ['$scope', '$http', function($scope, $http) {
  var self = this;

  this.init = function(data) {
    self.competition = data.competition;
    self.entry = {competition_id: data.competition.id};
  };

  this.submit = function() {
    $http.post("/entries", self.entry).then(
      function(response) {
        var data = response.data;
        if (data.success) {
          self.entry.completed = true;
        } else {
          self.errors = data.errors;
        }
      },
      function() {
        alert("ERROR!");
      }
    );
  };
}]);
