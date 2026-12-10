function toggleFullScreen(elem) {
  const action = document.fullscreenElement
    ? document.exitFullscreen()
    : elem.requestFullscreen();
  action.catch(function(error) {
    alert("Unable to change fullscreen mode: " + error.message);
  });
}
